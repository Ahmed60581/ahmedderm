import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

const kThreshold = 0.5; // number from notebook cell 7

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Interpreter? _it;
  int _size = 224;
  Uint8List? _photo;
  double? _score;

  @override
  void initState() {
    super.initState();
    Interpreter.fromAsset('assets/model/skin_cancer.tflite').then((it) {
      setState(() { _it = it; _size = it.getInputTensor(0).shape[1]; });
    });
  }

  Future<void> _pick(ImageSource s) async {
    final f = await ImagePicker().pickImage(source: s, maxWidth: 1600);
    if (f == null) return;
    final b = await f.readAsBytes();
    setState(() { _photo = b; _score = null; });
  }

  void _run() {
    final r = img.copyResize(img.decodeImage(_photo!)!, width: _size, height: _size);
    final input = Float32List(_size * _size * 3);
    var i = 0;
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final p = r.getPixel(x, y);
        input[i++] = p.r.toDouble();
        input[i++] = p.g.toDouble();
        input[i++] = p.b.toDouble();
      }
    }
    final out = Float32List(1);
    _it!.run(input, out);
    setState(() => _score = out[0]);
  }

  @override
  Widget build(BuildContext context) {
    final bad = (_score ?? 0) >= kThreshold;
    final c = bad ? const Color(0xFFE8590C) : const Color(0xFF12A06A);
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(backgroundColor: const Color(0xFF0D1B2A), title: const Text('AhmedDerm')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ClipRRect(borderRadius: BorderRadius.circular(14),
          child: _photo == null
            ? Container(height: 230, alignment: Alignment.center, color: Colors.white,
                child: const Text('Take or choose a photo'))
            : Image.memory(_photo!, height: 230, width: double.infinity, fit: BoxFit.cover)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => _pick(ImageSource.camera), child: const Text('Camera'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: () => _pick(ImageSource.gallery), child: const Text('Gallery'))),
        ]),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: (_photo == null || _it == null) ? null : _run,
          child: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Analyse'))),
        if (_score != null) ...[
          const SizedBox(height: 18),
          Text('${(_score! * 100).toStringAsFixed(1)}%',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800)),
          Text(bad ? 'Suspicious' : 'Low concern', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c)),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _score, minHeight: 8,
            backgroundColor: const Color(0xFFE3E8EF), color: c),
        ],
        const SizedBox(height: 22),
        const Text('Research project, not a medical diagnosis.',
          textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B7A8F), fontSize: 12.5)),
        const SizedBox(height: 10),
        const Text('Developed by Ahmed Mohamed Abdelrhman Ahmed\nID 224118319',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7A8F))),
      ]),
    );
  }
}
