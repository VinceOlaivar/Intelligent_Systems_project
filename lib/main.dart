import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:tflite_v2/tflite_v2.dart';

late List<CameraDescription> cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const EmotionApp());
}

class EmotionApp extends StatelessWidget {
  const EmotionApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: ThemeData.dark(),
        home: const EmotionDetector(),
      );
}

class EmotionDetector extends StatefulWidget {
  const EmotionDetector({super.key});
  @override
  State<EmotionDetector> createState() => _EmotionDetectorState();
}

class _EmotionDetectorState extends State<EmotionDetector> {
  CameraController? controller;
  String output = "Ready...";
  bool isBusy = false;

  @override
  void initState() {
    super.initState();
    loadModel().then((value) {
      initCamera();
    });
  }

  // 1. Load the AI Model
  loadModel() async {
    await Tflite.loadModel(
      model: "assets/emotion_model.tflite",
      labels: "assets/labels.txt",
    );
  }

  // 2. Initialize Camera & Start Stream
  initCamera() {
    controller = CameraController(cameras[0], ResolutionPreset.medium);
    controller!.initialize().then((value) {
      if (!mounted) return;
      setState(() {
        // This 'stream' sends every frame to the AI model
        controller!.startImageStream((image) {
          if (!isBusy) {
            isBusy = true;
            runModelOnFrame(image);
          }
        });
      });
    });
  }

  // 3. Run AI on each frame
  runModelOnFrame(CameraImage img) async {
    var predictions = await Tflite.runModelOnFrame(
      bytesList: img.planes.map((plane) => plane.bytes).toList(),
      imageHeight: img.height,
      imageWidth: img.width,
      imageMean: 0.0,   // Matches your Python normalization
      imageStd: 255.0,  // Matches your Python normalization
      rotation: 90,     // Common for Android portrait
      numResults: 1,
    );

    setState(() {
      output = predictions![0]['label'];
      isBusy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (controller == null || !controller!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text("Emotion Detector")),
      body: Column(
        children: [
          Expanded(child: CameraPreview(controller!)),
          Container(
            padding: const EdgeInsets.all(20),
            child: Text(
              output,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}