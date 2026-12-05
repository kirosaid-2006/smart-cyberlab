import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/chat_models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/comms_provider.dart';
import '../../../shared/widgets/state_views.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  final ConversationModel conversation;

  const ChatRoomScreen({super.key, required this.conversation});

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _msgCtrl = TextEditingController();
  final _picker = ImagePicker();
  bool _sendingImage = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final profile = ref.read(currentUserProfileProvider).value;
    final authUser = ref.read(authStateProvider).value;
    final uid = profile?.uid ?? authUser?.uid;
    final name = profile?.fullName ?? authUser?.displayName ?? 'Analyst';
    if (uid == null || _msgCtrl.text.trim().isEmpty) return;

    final text = _msgCtrl.text;
    _msgCtrl.clear();

    try {
      await ref.read(chatServiceProvider).sendTextMessage(
            conversationId: widget.conversation.id,
            senderId: uid,
            senderName: name,
            content: text,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _sendImage() async {
    final profile = ref.read(currentUserProfileProvider).value;
    final authUser = ref.read(authStateProvider).value;
    final uid = profile?.uid ?? authUser?.uid;
    final name = profile?.fullName ?? authUser?.displayName ?? 'Analyst';
    if (uid == null) return;

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 65,
    );
    if (picked == null) return;

    setState(() => _sendingImage = true);
    try {
      await ref.read(chatServiceProvider).sendImageMessage(
            conversationId: widget.conversation.id,
            senderId: uid,
            senderName: name,
            file: File(picked.path),
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _sendingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = ref.watch(currentUserProfileProvider).value?.uid ??
        ref.watch(authStateProvider).value?.uid;
    final messagesStream = ref
        .watch(chatServiceProvider)
        .watchMessages(widget.conversation.id);

    return Scaffold(
      appBar: AppBar(title: Text(widget.conversation.title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessageModel>>(
              stream: messagesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const CyberLoadingView(message: 'Syncing messages...');
                }
                if (snapshot.hasError) {
                  return CyberErrorRetryView(
                    message: snapshot.error.toString(),
                    onRetry: () => setState(() {}),
                  );
                }

                final messages = snapshot.data ?? [];
                if (myUid != null && messages.isNotEmpty) {
                  ref.read(chatServiceProvider).markMessagesRead(
                        conversationId: widget.conversation.id,
                        currentUid: myUid,
                        messages: messages,
                      );
                }

                if (messages.isEmpty) {
                  return const CyberEmptyView(
                    icon: Icons.chat_outlined,
                    title: 'Start the Discussion',
                    subtitle: 'Send a message or share threat screenshots.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMine = msg.senderId == myUid;
                    final isRead = msg.readBy.length > 1;
                    final time = DateFormat('HH:mm').format(msg.createdAt);

                    return Align(
                      alignment: isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMine
                              ? AppColors.lime.withValues(alpha: 0.14)
                              : AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isMine
                                ? AppColors.lime.withValues(alpha: 0.45)
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMine)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  msg.senderName,
                                  style: const TextStyle(
                                    color: AppColors.lime,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (msg.type == 'image') ...[
                              if (msg.attachmentUrl != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    msg.attachmentUrl!,
                                    height: 180,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else if (msg.inlineImageBase64 != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    base64Decode(msg.inlineImageBase64!),
                                    height: 180,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              const SizedBox(height: 4),
                            ],
                            Text(
                              msg.content,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  time,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 10.5,
                                  ),
                                ),
                                if (isMine) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    isRead
                                        ? Icons.done_all_rounded
                                        : Icons.done_rounded,
                                    size: 14,
                                    color: isRead
                                        ? AppColors.lime
                                        : AppColors.textSecondary,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_sendingImage)
            const LinearProgressIndicator(
              color: AppColors.lime,
              backgroundColor: AppColors.navSurface,
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.image_outlined,
                      color: AppColors.lime,
                    ),
                    onPressed: _sendingImage ? null : _sendImage,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      onSubmitted: (_) => _sendText(),
                      decoration: const InputDecoration(
                        hintText: 'Type message...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.lime,
                      foregroundColor: AppColors.background,
                    ),
                    onPressed: _sendText,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
