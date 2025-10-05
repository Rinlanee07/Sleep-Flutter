import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PetState {
  final String lottieAsset;
  final String message;
  final Color color;

  PetState({
    required this.lottieAsset,
    required this.message,
    required this.color,
  });
}

class PetAnimation extends StatefulWidget {
  final Color peachColor;

  const PetAnimation({super.key, required this.peachColor});

  @override
  State<PetAnimation> createState() => _PetAnimationState();
}

class _PetAnimationState extends State<PetAnimation> {
  late Future<PetState> _petStateFuture;

  @override
  void initState() {
    super.initState();
    _petStateFuture = _determinePetState();
  }

  Future<PetState> _determinePetState() async {
    final prefs = await SharedPreferences.getInstance();
    final selectedPet = prefs.getString('selected_pet') ?? 'cat';
    final isAwake = prefs.getBool('is_awake') ?? false;
    final now = DateTime.now();
    final hour = now.hour;

    String assetPrefix;
    switch (selectedPet) {
      case 'dog':
        assetPrefix = 'dog';
        break;
      case 'rabbit':
        assetPrefix = 'rabbit';
        break;
      case 'chicken':
        assetPrefix = 'chicken';
        break;
      default:
        assetPrefix = 'cat';
    }

    if (!isAwake && hour >= 6 && hour <= 10) {
      return PetState(
        lottieAsset: 'assets/lottie/${assetPrefix}_waking.json',
        message: 'ตื่นได้แล้วนะ! ☀️',
        color: Colors.orange.shade600,
      );
    } else if (hour >= 23 || hour < 6) {
      return PetState(
        lottieAsset: 'assets/lottie/${assetPrefix}_sleeping.json',
        message: 'ฝันดีนะ... 😴',
        color: Colors.indigo.shade600,
      );
    } else if (hour > 22) {
      return PetState(
        lottieAsset: 'assets/lottie/${assetPrefix}_concerned.json',
        message: 'วันนี้นอนดึกอีกแล้วหรอ? 😿',
        color: Colors.redAccent.shade700,
      );
    } else {
      return PetState(
        lottieAsset: 'assets/lottie/${assetPrefix}_happy.json',
        message: 'วันนี้พักผ่อนดีมากเลย! 💖',
        color: Colors.green.shade600,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      // ✅ ลบ margin แนวนอน → ติดขอบซ้าย-ขวา
      margin: const EdgeInsets.only(left: 0, right: 0, top: 12, bottom: 12),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Container(
        width: double.infinity, // ให้กว้างเต็มพื้นที่
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              widget.peachColor.withOpacity(0.95),
              widget.peachColor.withOpacity(0.8),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FutureBuilder<PetState>(
              future: _petStateFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return SizedBox(
                    height: 130,
                    child: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.brown.shade300),
                      ),
                    ),
                  );
                } else if (snapshot.hasError || !snapshot.hasData) {
                  return _buildFallbackContent();
                }

                final state = snapshot.data!;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 130,
                      child: Lottie.asset(
                        state.lottieAsset,
                        fit: BoxFit.contain,
                        repeat: true,
                        animate: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      state.message,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: state.color,
                        height: 1.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 130,
          child: Lottie.asset(
            'assets/lottie/cat_happy.json',
            fit: BoxFit.contain,
            repeat: true,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'โหลดข้อมูล...',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}