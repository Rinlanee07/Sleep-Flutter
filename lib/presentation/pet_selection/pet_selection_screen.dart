// lib/presentation/pet_selection/pet_selection_screen.dart
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/app_background.dart';

class PetSelectionScreen extends StatefulWidget {
  const PetSelectionScreen({super.key});

  @override
  State<PetSelectionScreen> createState() => _PetSelectionScreenState();
}

class _PetSelectionScreenState extends State<PetSelectionScreen> {
  static const List<PetOption> _pets = [
    PetOption(name: 'แมว', asset: 'cat', lottieFile: 'cat_happy.json'),
    PetOption(name: 'หมา', asset: 'dog', lottieFile: 'dog_happy.json'),
    PetOption(name: 'กระต่าย', asset: 'rabbit', lottieFile: 'rabbit_happy.json'),
    PetOption(name: 'ไก่', asset: 'chicken', lottieFile: 'chicken_happy.json'),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      blurAmount: 15.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.amber[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Choose your pet',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.brown,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 32),

                // Main Pet Display
                Expanded(
                  child: Center(
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Lottie.asset(
                          'assets/lottie/${_pets[_selectedIndex].lottieFile}',
                          fit: BoxFit.contain,
                          repeat: true,
                          reverse: false,
                          animate: true,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Carousel Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _selectedIndex = (_selectedIndex - 1 + _pets.length) % _pets.length;
                        });
                      },
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const NeverScrollableScrollPhysics(),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_pets.length, (index) {
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedIndex = index;
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: _selectedIndex == index
                                      ? Colors.white.withOpacity(0.7)
                                      : Colors.white.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.5),
                                    width: 2,
                                  ),
                                ),
                                child: Lottie.asset(
                                  'assets/lottie/${_pets[index].lottieFile}',
                                  fit: BoxFit.contain,
                                  repeat: true,
                                  animate: true,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _selectedIndex = (_selectedIndex + 1) % _pets.length;
                        });
                      },
                      icon: const Icon(Icons.arrow_forward_ios, color: Colors.white),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Confirm Button
                ElevatedButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('selected_pet', _pets[_selectedIndex].asset);
                    Navigator.of(context).pushReplacementNamed('/home');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink[200],
                    foregroundColor: Colors.brown,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'confirm',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PetOption {
  final String name;
  final String asset; // ใช้เป็น key เช่น 'cat'
  final String lottieFile; // ชื่อไฟล์ Lottie JSON

  const PetOption({
    required this.name,
    required this.asset,
    required this.lottieFile,
  });
}