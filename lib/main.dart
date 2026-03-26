import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

late List<CameraDescription> cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  cameras = await availableCameras();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          child: Text("Open Camera"),
          onPressed: () {
            showModalBottomSheet(
              context: context,
              builder: (_) => CameraSelector(),
            );
          },
        ),
      ),
    );
  }
}

class CameraSelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: cameras.length,
      itemBuilder: (context, index) {
        final cam = cameras[index];

        String name;
        IconData icon;

        switch (cam.lensDirection) {
          case CameraLensDirection.front:
            name = "Front Camera";
            icon = Icons.camera_front;
            break;
          case CameraLensDirection.back:
            name = "Back Camera";
            icon = Icons.camera_rear;
            break;
          case CameraLensDirection.external:
            name = "External Camera";
            icon = Icons.usb;
            break;
        }

        return ListTile(
          leading: Icon(icon),
          title: Text(name),
          subtitle: Text("Camera ID: $index"),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CameraPage(camera: cam),
              ),
            );
          },
        );
      },
    );
  }
}

class CameraPage extends StatefulWidget {
  final CameraDescription camera;

  const CameraPage({required this.camera});

  @override
  _CameraPageState createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  late CameraController controller;
  late Future<void> initController;

  double currentZoom = 1.0;
  double minZoom = 1.0;
  double maxZoom = 1.0;
  double baseZoom = 1.0;

  bool showInfo = true;

  @override
  void initState() {
    super.initState();

    controller = CameraController(
      widget.camera,
      ResolutionPreset.high,
    );

    initController = controller.initialize().then((_) async {
      minZoom = await controller.getMinZoomLevel();
      maxZoom = await controller.getMaxZoomLevel();

      setState(() {});

      // hide info setelah 3 detik
      Timer(Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            showInfo = false;
          });
        }
      });
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Widget _buildCameraInfo() {
    if (!controller.value.isInitialized ||
        controller.value.previewSize == null) {
      return SizedBox();
    }

    final size = controller.value.previewSize!;
    final mp = (size.width * size.height) / 1000000;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        "${size.width.toInt()} x ${size.height.toInt()} (~${mp.toStringAsFixed(1)} MP)",
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder(
        future: initController,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              children: [
                GestureDetector(
                  onScaleStart: (details) {
                    baseZoom = currentZoom;
                  },
                  onScaleUpdate: (details) async {
                    double zoom =
                        (baseZoom * details.scale).clamp(minZoom, maxZoom);

                    if ((zoom - currentZoom).abs() > 0.02) {
                      currentZoom = zoom;
                      await controller.setZoomLevel(zoom);
                    }
                  },
                  child: SizedBox.expand(
                    child: CameraPreview(controller),
                  ),
                ),

                Positioned(
                  top: 40,
                  left: 20,
                  child: showInfo ? _buildCameraInfo() : SizedBox(),
                ),
              ],
            );
          } else {
            return Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}