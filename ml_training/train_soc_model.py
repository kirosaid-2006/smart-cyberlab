"""
Trains a lightweight SOC Security Event Classifier on synthetic telemetry
features and exports a real TensorFlow Lite (TFL3 FlatBuffer) model
to assets/ml/soc_classifier.tflite.

Input shape: [1, 5] float32
  [0] failed_auth_rate       (0..1)
  [1] geo_anomaly_score      (0..1)
  [2] privilege_change_flag  (0..1)
  [3] outbound_data_volume   (0..1)
  [4] phishing_url_risk      (0..1)

Output shape: [1, 5] float32 probabilities:
  0: Normal Activity
  1: Brute Force Pattern
  2: Phishing Pattern
  3: Suspicious Login
  4: Privilege Escalation / Exfil
"""

import importlib
import json
import os
import sys
import numpy as np
import flatbuffers

import tflite.Model
import tflite.SubGraph
import tflite.Tensor
import tflite.Operator
import tflite.OperatorCode
import tflite.Buffer
import tflite.FullyConnectedOptions
import tflite.SoftmaxOptions
from tflite.Model import Model
from tflite.TensorType import TensorType
from tflite.BuiltinOperator import BuiltinOperator
from tflite.BuiltinOptions import BuiltinOptions


def _mod(name: str):
    importlib.import_module(name)
    return sys.modules[name]


TflModel = _mod("tflite.Model")
TflSubGraph = _mod("tflite.SubGraph")
TflTensor = _mod("tflite.Tensor")
TflOperator = _mod("tflite.Operator")
TflOperatorCode = _mod("tflite.OperatorCode")
TflBuffer = _mod("tflite.Buffer")
TflFcOpts = _mod("tflite.FullyConnectedOptions")
TflSoftmaxOpts = _mod("tflite.SoftmaxOptions")

CLASSES = [
    "Normal Activity",
    "Brute Force Pattern",
    "Phishing Pattern",
    "Suspicious Login",
    "Privilege Escalation / Exfil",
]


def generate_dataset(samples_per_class: int = 300, seed: int = 42):
    rng = np.random.default_rng(seed)
    prototypes = [
        np.array([0.08, 0.08, 0.02, 0.08, 0.02]),  # Normal Activity
        np.array([0.92, 0.25, 0.05, 0.05, 0.02]),  # Brute Force
        np.array([0.10, 0.20, 0.05, 0.05, 0.92]),  # Phishing
        np.array([0.25, 0.92, 0.12, 0.10, 0.05]),  # Suspicious Login
        np.array([0.15, 0.30, 0.88, 0.85, 0.05]),  # PrivEsc / Exfil
    ]

    xs, ys = [], []
    for cls_idx, proto in enumerate(prototypes):
        noise = rng.normal(loc=0.0, scale=0.12, size=(samples_per_class, 5))
        pts = np.clip(proto + noise, 0.0, 1.0)
        xs.append(pts)
        ys.append(np.full(samples_per_class, cls_idx, dtype=np.int64))

    X = np.vstack(xs).astype(np.float32)
    y = np.concatenate(ys)
    perm = rng.permutation(len(X))
    return X[perm], y[perm]


def softmax(logits: np.ndarray) -> np.ndarray:
    shifted = logits - np.max(logits, axis=1, keepdims=True)
    exps = np.exp(shifted)
    return exps / np.sum(exps, axis=1, keepdims=True)


def train_classifier(X_train, y_train, X_val, y_val, epochs=600, lr=0.4):
    rng = np.random.default_rng(7)
    W = rng.normal(0.0, 0.1, size=(5, 5)).astype(np.float32)
    b = np.zeros(5, dtype=np.float32)

    n = len(X_train)
    one_hot = np.eye(5, dtype=np.float32)[y_train]

    for _ in range(epochs):
        logits = X_train @ W + b
        probs = softmax(logits)
        grad_logits = (probs - one_hot) / n
        grad_W = X_train.T @ grad_logits
        grad_b = np.sum(grad_logits, axis=0)
        W -= lr * grad_W.astype(np.float32)
        b -= lr * grad_b.astype(np.float32)

    val_preds = np.argmax(softmax(X_val @ W + b), axis=1)
    acc = float(np.mean(val_preds == y_val))
    return W, b, acc


def export_tflite(W: np.ndarray, b: np.ndarray, out_path: str):
    """
    Exports y = softmax(x @ W + b) as a standard TFLite v3 FlatBuffer:
    TFLite FULLY_CONNECTED expects weights shaped [output_dim, input_dim] = W.T.
    """
    builder = flatbuffers.Builder(2048)

    weights_bytes = W.T.astype(np.float32).tobytes()
    bias_bytes = b.astype(np.float32).tobytes()

    w_vec = builder.CreateByteVector(weights_bytes)
    TflBuffer.Start(builder)
    TflBuffer.AddData(builder, w_vec)
    buf_w = TflBuffer.End(builder)

    b_vec = builder.CreateByteVector(bias_bytes)
    TflBuffer.Start(builder)
    TflBuffer.AddData(builder, b_vec)
    buf_b = TflBuffer.End(builder)

    TflBuffer.Start(builder)
    buf_empty = TflBuffer.End(builder)

    TflModel.StartBuffersVector(builder, 3)
    builder.PrependUOffsetTRelative(buf_b)
    builder.PrependUOffsetTRelative(buf_w)
    builder.PrependUOffsetTRelative(buf_empty)
    buffers_vec = builder.EndVector()

    TflOperatorCode.Start(builder)
    TflOperatorCode.AddDeprecatedBuiltinCode(builder, BuiltinOperator.FULLY_CONNECTED)
    TflOperatorCode.AddBuiltinCode(builder, BuiltinOperator.FULLY_CONNECTED)
    TflOperatorCode.AddVersion(builder, 1)
    op_fc = TflOperatorCode.End(builder)

    TflOperatorCode.Start(builder)
    TflOperatorCode.AddDeprecatedBuiltinCode(builder, BuiltinOperator.SOFTMAX)
    TflOperatorCode.AddBuiltinCode(builder, BuiltinOperator.SOFTMAX)
    TflOperatorCode.AddVersion(builder, 1)
    op_sm = TflOperatorCode.End(builder)

    TflModel.StartOperatorCodesVector(builder, 2)
    builder.PrependUOffsetTRelative(op_sm)
    builder.PrependUOffsetTRelative(op_fc)
    opcodes_vec = builder.EndVector()

    def make_tensor(name: str, shape: list[int], buf_idx: int):
        name_off = builder.CreateString(name)
        TflTensor.StartShapeVector(builder, len(shape))
        for dim in reversed(shape):
            builder.PrependInt32(dim)
        shape_vec = builder.EndVector()
        TflTensor.Start(builder)
        TflTensor.AddShape(builder, shape_vec)
        TflTensor.AddType(builder, TensorType.FLOAT32)
        TflTensor.AddBuffer(builder, buf_idx)
        TflTensor.AddName(builder, name_off)
        return TflTensor.End(builder)

    t_in = make_tensor("soc_features", [1, 5], 0)
    t_w = make_tensor("fc_weights", [5, 5], 1)
    t_b = make_tensor("fc_bias", [5], 2)
    t_logits = make_tensor("logits", [1, 5], 0)
    t_out = make_tensor("class_probabilities", [1, 5], 0)

    TflSubGraph.StartTensorsVector(builder, 5)
    for t in reversed([t_in, t_w, t_b, t_logits, t_out]):
        builder.PrependUOffsetTRelative(t)
    tensors_vec = builder.EndVector()

    # Op 0: FULLY_CONNECTED (inputs [0, 1, 2], output [3])
    TflFcOpts.Start(builder)
    fc_opts = TflFcOpts.End(builder)
    TflOperator.StartInputsVector(builder, 3)
    builder.PrependInt32(2)
    builder.PrependInt32(1)
    builder.PrependInt32(0)
    fc_in = builder.EndVector()
    TflOperator.StartOutputsVector(builder, 1)
    builder.PrependInt32(3)
    fc_out = builder.EndVector()
    TflOperator.Start(builder)
    TflOperator.AddOpcodeIndex(builder, 0)
    TflOperator.AddInputs(builder, fc_in)
    TflOperator.AddOutputs(builder, fc_out)
    TflOperator.AddBuiltinOptionsType(builder, BuiltinOptions.FullyConnectedOptions)
    TflOperator.AddBuiltinOptions(builder, fc_opts)
    op0 = TflOperator.End(builder)

    # Op 1: SOFTMAX (inputs [3], output [4])
    TflSoftmaxOpts.Start(builder)
    TflSoftmaxOpts.AddBeta(builder, 1.0)
    sm_opts = TflSoftmaxOpts.End(builder)
    TflOperator.StartInputsVector(builder, 1)
    builder.PrependInt32(3)
    sm_in = builder.EndVector()
    TflOperator.StartOutputsVector(builder, 1)
    builder.PrependInt32(4)
    sm_out = builder.EndVector()
    TflOperator.Start(builder)
    TflOperator.AddOpcodeIndex(builder, 1)
    TflOperator.AddInputs(builder, sm_in)
    TflOperator.AddOutputs(builder, sm_out)
    TflOperator.AddBuiltinOptionsType(builder, BuiltinOptions.SoftmaxOptions)
    TflOperator.AddBuiltinOptions(builder, sm_opts)
    op1 = TflOperator.End(builder)

    TflSubGraph.StartOperatorsVector(builder, 2)
    builder.PrependUOffsetTRelative(op1)
    builder.PrependUOffsetTRelative(op0)
    ops_vec = builder.EndVector()

    TflSubGraph.StartInputsVector(builder, 1)
    builder.PrependInt32(0)
    sg_in = builder.EndVector()

    TflSubGraph.StartOutputsVector(builder, 1)
    builder.PrependInt32(4)
    sg_out = builder.EndVector()

    sg_name = builder.CreateString("soc_event_classifier")
    TflSubGraph.Start(builder)
    TflSubGraph.AddTensors(builder, tensors_vec)
    TflSubGraph.AddInputs(builder, sg_in)
    TflSubGraph.AddOutputs(builder, sg_out)
    TflSubGraph.AddOperators(builder, ops_vec)
    TflSubGraph.AddName(builder, sg_name)
    sg = TflSubGraph.End(builder)

    TflModel.StartSubgraphsVector(builder, 1)
    builder.PrependUOffsetTRelative(sg)
    sgs_vec = builder.EndVector()

    desc = builder.CreateString("CYBERLAB SOC Event Classifier v1")
    TflModel.Start(builder)
    TflModel.AddVersion(builder, 3)
    TflModel.AddOperatorCodes(builder, opcodes_vec)
    TflModel.AddSubgraphs(builder, sgs_vec)
    TflModel.AddDescription(builder, desc)
    TflModel.AddBuffers(builder, buffers_vec)
    model = TflModel.End(builder)

    builder.Finish(model, b"TFL3")
    raw = bytes(builder.Output())
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(raw)
    return len(raw)


if __name__ == "__main__":
    X, y = generate_dataset()
    split = int(0.8 * len(X))
    W, b, val_acc = train_classifier(X[:split], y[:split], X[split:], y[split:])

    out_tflite = os.path.join("assets", "ml", "soc_classifier.tflite")
    size_bytes = export_tflite(W, b, out_tflite)

    with open(out_tflite, "rb") as f:
        loaded = Model.GetRootAs(f.read(), 0)
    assert loaded.Version() == 3
    assert loaded.SubgraphsLength() == 1

    meta_path = os.path.join("assets", "ml", "labels.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(
            {
                "classes": CLASSES,
                "validationAccuracy": round(val_acc, 4),
                "datasetSamples": len(X),
                "features": [
                    "failed_auth_rate",
                    "geo_anomaly_score",
                    "privilege_change_flag",
                    "outbound_data_volume",
                    "phishing_url_risk",
                ],
            },
            f,
            indent=2,
        )

    print(f"Trained SOC TFLite model: acc={val_acc:.4f}, size={size_bytes} bytes")
