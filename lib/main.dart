import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'dart:convert';
import 'dart:typed_data';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IMU Hand Control',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const IMUHandControlPage(),
    );
  }
}

// Example page showing how to use the Hand3DViewer widget
class IMUHandControlPage extends StatefulWidget {
  const IMUHandControlPage({Key? key}) : super(key: key);

  @override
  State<IMUHandControlPage> createState() => _IMUHandControlPageState();
}

class _IMUHandControlPageState extends State<IMUHandControlPage> {
  final GlobalKey<Hand3DViewerState> _viewerKey = GlobalKey<Hand3DViewerState>();
  
  // Example IMU values
  double _rotationX = 0.0;
  double _rotationY = 0.0;
  double _rotationZ = 0.0;

  void _updateRotation() {
    // Example: Update the 3D model based on IMU data
    _viewerKey.currentState?.updateBoneRotations(_rotationX, _rotationY, _rotationZ);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IMU Hand Control'),
        backgroundColor: Colors.blue.shade700,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Top 50% - 3D Viewer
          Expanded(
            flex: 1,
            child: Container(
              color: Colors.grey.shade100,
              padding: const EdgeInsets.all(16),
              child: Hand3DViewer(
                key: _viewerKey,
                modelPath: 'assets/models/rigged_lowpoly_hand.glb',
              ),
            ),
          ),
          
          // Bottom 50% - Controls and IMU Data
          Expanded(
            flex: 1,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IMU Control Panel',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Rotation X Slider
                  _buildSlider(
                    'Rotation X',
                    _rotationX,
                    (value) {
                      setState(() {
                        _rotationX = value;
                        _updateRotation();
                      });
                    },
                  ),
                  
                  // Rotation Y Slider
                  _buildSlider(
                    'Rotation Y',
                    _rotationY,
                    (value) {
                      setState(() {
                        _rotationY = value;
                        _updateRotation();
                      });
                    },
                  ),
                  
                  // Rotation Z Slider
                  _buildSlider(
                    'Rotation Z',
                    _rotationZ,
                    (value) {
                      setState(() {
                        _rotationZ = value;
                        _updateRotation();
                      });
                    },
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Reset Button
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _rotationX = 0.0;
                          _rotationY = 0.0;
                          _rotationZ = 0.0;
                          _updateRotation();
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset Rotation'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Info text
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Connect your IMU sensor to control the hand model in real-time',
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider(String label, double value, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Text(
              value.toStringAsFixed(2),
              style: TextStyle(
                color: Colors.blue.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: -3.14,
          max: 3.14,
          onChanged: onChanged,
          activeColor: Colors.blue.shade600,
        ),
      ],
    );
  }
}

// Reusable 3D Hand Viewer Widget
class Hand3DViewer extends StatefulWidget {
  final String modelPath;
  
  const Hand3DViewer({
    Key? key,
    required this.modelPath,
  }) : super(key: key);

  @override
  State<Hand3DViewer> createState() => Hand3DViewerState();
}

class Hand3DViewerState extends State<Hand3DViewer> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String? _modelBase64;

  @override
  void initState() {
    super.initState();
    _loadModelAndInitialize();
  }

  Future<void> _loadModelAndInitialize() async {
    try {
      final ByteData data = await rootBundle.load(widget.modelPath);
      final Uint8List bytes = data.buffer.asUint8List();
      _modelBase64 = base64Encode(bytes);
    } catch (e) {
      debugPrint('Error loading GLB file: $e');
      // Show error in UI
      setState(() {
        _isLoading = false;
      });
      return;
    }
    
    _initializeWebView();
  }

  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
            if (_modelBase64 != null) {
              _injectModelData();
            }
          },
        ),
      )
      ..loadHtmlString(_getHtmlContent());
  }

  void _injectModelData() async {
    await _controller.runJavaScript('''
      window.modelBase64Data = "$_modelBase64";
      loadGLTFModel();
    ''');
  }

  // Public method to update bone rotations from IMU data
  void updateBoneRotations(double x, double y, double z) {
    _controller.runJavaScript('''
      if (window.rootJoint) {
        window.rootJoint.rotation.set($x, $y, $z);
      }
    ''');
  }

  String _getHtmlContent() {
    return '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
        body {
            margin: 0;
            padding: 0;
            background: #f8f8f8;
            overflow: hidden;
        }
        #viewport {
            width: 100%;
            height: 100vh;
        }
        #errorMessage {
            position: absolute;
            top: 50%;
            left: 50%;
            transform: translate(-50%, -50%);
            color: #ff0000;
            font-family: Arial, sans-serif;
            text-align: center;
            display: none;
        }
    </style>
</head>
<body>
    <div id="viewport"></div>
    <div id="errorMessage">Failed to load 3D model</div>

    <script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js"></script>
    <script>
        let scene, camera, renderer, model;
        window.rootJoint = null;

        // Initialize scene
        function init() {
            // Scene
            scene = new THREE.Scene();
            scene.background = new THREE.Color(0xf8f8f8);

            // Fixed camera configuration
            camera = new THREE.PerspectiveCamera(
                45,
                window.innerWidth / window.innerHeight,
                0.01,
                100
            );
            
            // Fixed camera position and target
            camera.position.set(1.653, -1.189, -0.116);
            camera.lookAt(-0.058, 0.000, 0.139);

            // Renderer
            renderer = new THREE.WebGLRenderer({ 
                antialias: true,
                alpha: true
            });
            renderer.setSize(window.innerWidth, window.innerHeight);
            renderer.shadowMap.enabled = true;
            renderer.shadowMap.type = THREE.PCFSoftShadowMap;
            document.getElementById('viewport').appendChild(renderer.domElement);

            // Lighting setup
            const ambientLight = new THREE.AmbientLight(0xffffff, 0.6);
            scene.add(ambientLight);

            const directionalLight = new THREE.DirectionalLight(0xffffff, 0.8);
            directionalLight.position.set(5, 10, 5);
            directionalLight.castShadow = true;
            directionalLight.shadow.camera.near = 0.1;
            directionalLight.shadow.camera.far = 50;
            directionalLight.shadow.mapSize.width = 2048;
            directionalLight.shadow.mapSize.height = 2048;
            scene.add(directionalLight);

            const fillLight = new THREE.DirectionalLight(0xffffff, 0.3);
            fillLight.position.set(-5, 0, -5);
            scene.add(fillLight);

            // Start animation
            animate();
            
            // Handle window resize
            window.addEventListener('resize', onWindowResize);
        }

        // Load GLTF model
        window.loadGLTFModel = function() {
            if (!window.modelBase64Data) {
                document.getElementById('errorMessage').style.display = 'block';
                return;
            }

            const loader = new THREE.GLTFLoader();
            
            try {
                const binaryString = atob(window.modelBase64Data);
                const bytes = new Uint8Array(binaryString.length);
                
                for (let i = 0; i < binaryString.length; i++) {
                    bytes[i] = binaryString.charCodeAt(i);
                }
                
                const blob = new Blob([bytes], { type: 'model/gltf-binary' });
                const url = URL.createObjectURL(blob);
                
                loader.load(url, function(gltf) {
                    model = gltf.scene;
                    
                    // Enable shadows
                    model.traverse((child) => {
                        if (child.isMesh) {
                            child.castShadow = true;
                            child.receiveShadow = true;
                        }
                    });
                    
                    // Center the model
                    const box = new THREE.Box3().setFromObject(model);
                    const center = box.getCenter(new THREE.Vector3());
                    model.position.sub(center);
                    
                    // Scale model to fit
                    const size = box.getSize(new THREE.Vector3());
                    const maxDim = Math.max(size.x, size.y, size.z);
                    const scale = 2.0 / maxDim;
                    model.scale.multiplyScalar(scale);
                    
                    // Find bones for IMU control
                    model.traverse((child) => {
                        if (child.isSkinnedMesh && child.skeleton) {
                            const bones = child.skeleton.bones;
                            bones.forEach(bone => {
                                if (bone.name === 'Armature_rootJoint' || 
                                    bone.name.includes('root') || 
                                    bone.name.includes('Root')) {
                                    window.rootJoint = bone;
                                    console.log('Found root joint:', bone.name);
                                }
                            });
                        }
                    });
                    
                    // If no root joint found, use the model itself
                    if (!window.rootJoint) {
                        window.rootJoint = model;
                        console.log('Using model as root for rotation');
                    }
                    
                    scene.add(model);
                    URL.revokeObjectURL(url);
                    
                }, undefined, function(error) {
                    console.error('Error loading model:', error);
                    document.getElementById('errorMessage').style.display = 'block';
                });
            } catch (error) {
                console.error('Error processing model:', error);
                document.getElementById('errorMessage').style.display = 'block';
            }
        };

        // Animation loop
        function animate() {
            requestAnimationFrame(animate);
            renderer.render(scene, camera);
        }

        // Handle window resize
        function onWindowResize() {
            camera.aspect = window.innerWidth / window.innerHeight;
            camera.updateProjectionMatrix();
            renderer.setSize(window.innerWidth, window.innerHeight);
        }

        // Start
        init();
    </script>
</body>
</html>
    ''';
  }

  @override
  Widget build(BuildContext context) {
    if (_modelBase64 == null && !_isLoading) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              SizedBox(height: 16),
              Text(
                'Failed to load 3D model',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Check if the GLB file exists in assets',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(),
              )
            else
              WebViewWidget(controller: _controller),
          ],
        ),
      ),
    );
  }
}