import 'package:flutter/material.dart';

class SocialCodeSheet extends StatefulWidget {
  const SocialCodeSheet({super.key, required this.provider});

  final String provider;

  @override
  State<SocialCodeSheet> createState() => _SocialCodeSheetState();
}

class _SocialCodeSheetState extends State<SocialCodeSheet> {
  final TextEditingController codeController = TextEditingController();
  final TextEditingController stateController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.of(context).viewInsets + const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${widget.provider.toUpperCase()} 인증 코드 입력', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: codeController,
            decoration: const InputDecoration(labelText: 'authorizationCode'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: stateController,
            decoration: const InputDecoration(labelText: 'state (옵션)'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop((codeController.text, stateController.text));
            },
            child: const Text('확인'),
          ),
          const SizedBox(height: 8),
          const Text('SDK 연동 전까지는 발급받은 authorizationCode를 직접 입력하세요.', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
