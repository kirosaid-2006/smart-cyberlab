import '../models/scenario_model.dart';
import '../models/security_event_model.dart';

/// Provides deterministic, completely isolated synthetic training scenarios.
class ScenarioBank {
  ScenarioBank._();

  static List<AttackScenario> get defaultScenarios {
    final baseTime = DateTime(2026, 12, 5, 2, 14, 0);

    return [
      AttackScenario(
        id: 'scn_brute_force',
        title: 'SSH & Portal Brute Force Surge',
        description:
            'Detect and contain rapid automated credential-stuffing attempts targeting an internal admin account from a foreign exit node.',
        category: 'Brute Force',
        difficulty: 'Easy',
        learningObjectives: const [
          'Spot high-frequency failed authentication bursts',
          'Correlate repeated failures from a single source IP',
          'Classify severity and recommend IP containment',
        ],
        durationMinutes: 5,
        xpReward: 150,
        ruleId: 'RULE-AUTH-001',
        ruleConditionSummary:
            '>= 10 failed logins from the same IP within 60 seconds',
        mitreTechnique: 'T1110 - Brute Force',
        defaultSeverity: 'Critical',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Block Source IP & Enforce MFA',
        mlFeatures: const [0.95, 0.35, 0.05, 0.05, 0.0],
        syntheticEvents: [
          SecurityEvent(
            id: 'bf_1',
            timestamp: baseTime,
            eventType: 'AUTH_OK',
            sourceIp: '10.24.1.15',
            destinationIp: '10.0.0.10',
            username: 'svc_monitor',
            message: 'Routine health check login succeeded',
          ),
          ...List.generate(12, (i) {
            return SecurityEvent(
              id: 'bf_fail_$i',
              timestamp: baseTime.add(Duration(seconds: 4 + (i * 3))),
              eventType: 'AUTH_FAIL',
              sourceIp: '185.220.101.42',
              destinationIp: '10.0.0.10',
              username: i % 2 == 0 ? 'admin' : 'root',
              message:
                  'SSH invalid password attempt #${i + 1} (sshd port 22)',
              isSuspicious: true,
            );
          }),
          SecurityEvent(
            id: 'bf_alert',
            timestamp: baseTime.add(const Duration(seconds: 45)),
            eventType: 'IDS_TRIGGER',
            sourceIp: '185.220.101.42',
            destinationIp: '10.0.0.10',
            username: 'admin',
            message: 'Threshold exceeded: 12 consecutive SSH auth failures',
            isSuspicious: true,
          ),
        ],
      ),
      AttackScenario(
        id: 'scn_phishing',
        title: 'Spoofed Payroll MFA Phishing',
        description:
            'Investigate a flagged corporate email urging staff to re-verify payroll credentials on a lookalike domain.',
        category: 'Phishing',
        difficulty: 'Easy',
        learningObjectives: const [
          'Analyze SPF/DKIM authentication failures',
          'Detect typosquatted phishing URLs',
          'Contain exposed credentials before lateral movement',
        ],
        durationMinutes: 5,
        xpReward: 150,
        ruleId: 'RULE-MAIL-004',
        ruleConditionSummary:
            'SPF=FAIL + urgent credential link to newly registered domain',
        mitreTechnique: 'T1566.002 - Spearphishing Link',
        defaultSeverity: 'High',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Quarantine Email & Reset Password',
        mlFeatures: const [0.10, 0.25, 0.05, 0.05, 0.96],
        syntheticEvents: [
          SecurityEvent(
            id: 'ph_1',
            timestamp: baseTime.add(const Duration(minutes: 10)),
            eventType: 'MAIL_GATEWAY',
            sourceIp: '91.132.147.88',
            username: 'sara.hr@cyberlab.edu',
            message:
                'Inbound email subject="URGENT: Payroll MFA Suspended" from=hr-support@payr0ll-portal.xyz',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'ph_2',
            timestamp: baseTime.add(const Duration(minutes: 10, seconds: 5)),
            eventType: 'SPF_CHECK',
            sourceIp: '91.132.147.88',
            username: 'sara.hr@cyberlab.edu',
            message: 'SPF=FAIL DKIM=NONE DMARC=QUARANTINE',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'ph_3',
            timestamp: baseTime.add(const Duration(minutes: 11)),
            eventType: 'PROXY_HTTP',
            sourceIp: '10.24.4.89',
            destinationIp: '104.21.99.12',
            username: 'sara.hr',
            message:
                'GET https://payr0ll-portal.xyz/auth/verify?token=demo_indicator (User clicked link)',
            isSuspicious: true,
          ),
        ],
      ),
      AttackScenario(
        id: 'scn_suspicious_login',
        title: 'Impossible Travel Login Anomaly',
        description:
            'An engineering account authenticated from two distant countries within 8 minutes outside business hours.',
        category: 'Suspicious Login',
        difficulty: 'Medium',
        learningObjectives: const [
          'Compare geolocation and login timestamps',
          'Distinguish impossible travel from normal VPN usage',
          'Decide whether account suspension is required',
        ],
        durationMinutes: 6,
        xpReward: 180,
        ruleId: 'RULE-GEO-007',
        ruleConditionSummary:
            'Successful logins > 2000 km apart within 15 minutes',
        mitreTechnique: 'T1078 - Valid Accounts',
        defaultSeverity: 'High',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Disable Account & Revoke Sessions',
        mlFeatures: const [0.30, 0.95, 0.15, 0.10, 0.05],
        syntheticEvents: [
          SecurityEvent(
            id: 'sl_1',
            timestamp: baseTime,
            eventType: 'SSO_LOGIN',
            sourceIp: '156.200.45.12',
            username: 'eng_karim',
            message: 'Login OK geo=Alexandria,EG device=MacBook-Pro',
          ),
          SecurityEvent(
            id: 'sl_2',
            timestamp: baseTime.add(const Duration(minutes: 8)),
            eventType: 'SSO_LOGIN',
            sourceIp: '194.36.88.210',
            username: 'eng_karim',
            message:
                'Login OK geo=Frankfurt,DE ASN=AS208091 (Hosting/Tor Exit) UA=curl/8.4',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'sl_3',
            timestamp: baseTime.add(const Duration(minutes: 9)),
            eventType: 'API_ACCESS',
            sourceIp: '194.36.88.210',
            username: 'eng_karim',
            message: 'Enumerated /api/v1/secrets/keys immediately after login',
            isSuspicious: true,
          ),
        ],
      ),
      AttackScenario(
        id: 'scn_priv_esc',
        title: 'Unauthorized Admin Privilege Escalation',
        description:
            'A junior intern account executed an encoded script and gained Domain Administrator membership.',
        category: 'Privilege Escalation',
        difficulty: 'Hard',
        learningObjectives: const [
          'Track group membership modification events',
          'Spot encoded PowerShell / script indicators',
          'Escalate and contain compromised privileged accounts',
        ],
        durationMinutes: 7,
        xpReward: 220,
        ruleId: 'RULE-IAM-012',
        ruleConditionSummary:
            'Non-admin user added to Admin Group right after script execution',
        mitreTechnique: 'T1068 / T1098 - Account Manipulation',
        defaultSeverity: 'Critical',
        expectedConclusion: 'Requires Escalation',
        expectedResponse: 'Disable Account & Escalate to Tier-2',
        mlFeatures: const [0.20, 0.25, 0.98, 0.20, 0.0],
        syntheticEvents: [
          SecurityEvent(
            id: 'pe_1',
            timestamp: baseTime,
            eventType: 'EDR_PROCESS',
            sourceIp: '10.24.8.44',
            username: 'intern_ali',
            message:
                'powershell.exe -EncodedCommand SQBFAFgAIAAoAE4AZQB3AC0ATwBiAGoAZQBjAHQ... (simulated)',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'pe_2',
            timestamp: baseTime.add(const Duration(seconds: 18)),
            eventType: 'IAM_AUDIT',
            sourceIp: '10.24.8.44',
            username: 'intern_ali',
            message:
                'EventID 4728: User intern_ali added to security-enabled group Domain Admins',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'pe_3',
            timestamp: baseTime.add(const Duration(seconds: 35)),
            eventType: 'AUTH_POLICY',
            sourceIp: '10.24.8.44',
            destinationIp: '10.0.0.5',
            username: 'intern_ali',
            message: 'Attempted SAM/NTDS backup utility launch on DC-01',
            isSuspicious: true,
          ),
        ],
      ),
      AttackScenario(
        id: 'scn_exfil',
        title: 'Late-Night Sensitive Data Exfiltration',
        description:
            'Unusually large encrypted archive transfer detected outbound from finance server at 03:14 AM.',
        category: 'Data Exfiltration',
        difficulty: 'Hard',
        learningObjectives: const [
          'Inspect outbound byte spikes at off-peak hours',
          'Correlate database dump activity with external transfer',
          'Recommend immediate network egress block',
        ],
        durationMinutes: 7,
        xpReward: 220,
        ruleId: 'RULE-NET-019',
        ruleConditionSummary:
            'Outbound transfer > 300 MB to uncategorized IP during off-hours',
        mitreTechnique: 'T1041 - Exfiltration Over C2 Channel',
        defaultSeverity: 'Critical',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Block Destination IP & Isolate Host',
        mlFeatures: const [0.15, 0.40, 0.35, 0.97, 0.0],
        syntheticEvents: [
          SecurityEvent(
            id: 'ex_1',
            timestamp: baseTime.add(const Duration(hours: 1)),
            eventType: 'DB_QUERY',
            sourceIp: '10.0.2.21',
            username: 'fin_backup',
            message: 'SELECT * FROM customer_records INTO OUTFILE dump.tar.gz',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'ex_2',
            timestamp: baseTime.add(const Duration(hours: 1, minutes: 2)),
            eventType: 'FIREWALL_EGRESS',
            sourceIp: '10.0.2.21',
            destinationIp: '45.142.120.99',
            username: 'fin_backup',
            message: 'TCP/443 outbound bytes=428MB duration=95s dst_country=RU',
            isSuspicious: true,
          ),
          SecurityEvent(
            id: 'ex_3',
            timestamp: baseTime.add(const Duration(hours: 1, minutes: 4)),
            eventType: 'DLP_ALERT',
            sourceIp: '10.0.2.21',
            destinationIp: '45.142.120.99',
            message: 'DLP flagged compressed archive signature leaving perimeter',
            isSuspicious: true,
          ),
        ],
      ),
    ];
  }
}
