import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_theme.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _typed = TextEditingController();
  var _done = false;

  void _give(String? text) {
    if (_done || text == null || text.isEmpty) return;
    _done = true;
    Navigator.of(context).pop(text);
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quét mã trên laptop')),
    body: Column(
      children: [
        Expanded(
          child: MobileScanner(
            onDetect: (found) => _give(found.barcodes.firstOrNull?.rawValue),
            errorBuilder: (_, _) => const Center(
              child: Padding(
                padding: EdgeInsets.all(Gap.xl),
                child: Text(
                  'Không mở được máy ảnh: cấp quyền máy ảnh cho app, '
                  'hoặc dán mã vào ô dưới.',
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Gap.l),
          child: TextField(
            controller: _typed,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Hoặc dán mã'),
            onSubmitted: _give,
          ),
        ),
      ],
    ),
  );
}
