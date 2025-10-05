import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/app_background.dart';
import '../../data/db_helper.dart';
import '../../models/pet_profile.dart';
import '../pet_selection/pet_selection_screen.dart';

class PetDetailPage extends StatefulWidget {
  const PetDetailPage({super.key});

  @override
  State<PetDetailPage> createState() => _PetDetailPageState();
}

class _PetDetailPageState extends State<PetDetailPage> {
  late Future<PetProfile?> _loadPet;

  @override
  void initState() {
    super.initState();
    _loadPet = _loadSelectedPet();
  }

  Future<PetProfile?> _loadSelectedPet() async {
    final prefs = await SharedPreferences.getInstance();
    final petAsset = prefs.getString('selected_pet') ?? 'cat';

    final dbHelper = DatabaseHelper();
    final petMap = await dbHelper.getSelectedPet();
    PetProfile? pet = petMap != null ? PetProfile.fromMap(petMap) : null;

    if (pet == null) {
      pet = PetProfile(
        name: 'Molly',
        species: 'Golden Retriever',
        gender: 'Female',
        dateOfBirth: '05.08.2022',
        happinessLevel: 85,
        petAsset: petAsset,
      );
      await dbHelper.insertPet(pet.toMap());
    } else if (pet.petAsset != petAsset) {
      pet = PetProfile(
        id: pet.id,
        name: pet.name,
        species: pet.species,
        gender: pet.gender,
        dateOfBirth: pet.dateOfBirth,
        happinessLevel: pet.happinessLevel,
        petAsset: petAsset,
      );
      await dbHelper.updatePet(pet.toMap());
    }

    // ป้องกันค่า happiness ผิดปกติ
    if (pet.happinessLevel < 0 || pet.happinessLevel > 100) {
      pet = PetProfile(
        id: pet.id,
        name: pet.name,
        species: pet.species,
        gender: pet.gender,
        dateOfBirth: pet.dateOfBirth,
        happinessLevel: 85, // ค่า default ปลอดภัย
        petAsset: pet.petAsset,
      );
      await dbHelper.updatePet(pet.toMap());
    }

    return pet;
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      blurAmount: 20.0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: FutureBuilder<PetProfile?>(
          future: _loadPet,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.pink),
                    SizedBox(height: 16),
                    Text(
                      'กำลังเรียกสัตว์เลี้ยงมาหาคุณ...',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              );
            } else if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Lottie.asset(
                      'assets/lottie/dog_concerned.json',
                      width: 150,
                      height: 150,
                      repeat: false,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'เกิดข้อผิดพลาด: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              );
            } else if (!snapshot.hasData) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Lottie.asset(
                      'assets/lottie/cat_sleeping.json',
                      width: 150,
                      height: 150,
                      repeat: false,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'ไม่พบสัตว์เลี้ยงของคุณ 😢\nลองเลือกใหม่สิ!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              );
            }

            final pet = snapshot.data!;
            final petData = getPetByAsset(pet.petAsset);
            final isLargeScreen = MediaQuery.of(context).size.width > 600;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      const Text(
                        'สัตว์เลี้ยงของคุณ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Caveat',
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Lottie Pet (Main Animation)
                      Container(
                        width: isLargeScreen ? 280 : 220,
                        height: isLargeScreen ? 280 : 220,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Lottie.asset(
                            'assets/lottie/${petData.lottieFile}',
                            fit: BoxFit.contain,
                            repeat: true,
                            animate: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Name + Icon
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            pet.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.pets_rounded,
                            color: Colors.amber.shade300,
                            size: 28,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pet.species,
                        style: TextStyle(
                          color: Colors.grey[300],
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Info Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfoRow('เพศ', [
                              Text(pet.gender),
                              const SizedBox(width: 6),
                              Icon(
                                pet.gender == 'Male' ? Icons.male : Icons.female,
                                color: pet.gender == 'Male'
                                    ? Colors.blueAccent
                                    : Colors.pinkAccent,
                                size: 20,
                              ),
                            ]),
                            const Divider(height: 24, color: Colors.white24),
                            _buildInfoRow('วันเกิด', [Text(pet.dateOfBirth)]),
                            const Divider(height: 24, color: Colors.white24),
                            _buildHappinessSection(pet.petAsset, pet.happinessLevel),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      // Action Buttons
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildActionButton(
                            icon: Icons.edit,
                            label: 'เปลี่ยนสัตว์เลี้ยง',
                            color: const Color(0xFF7267EF),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const PetSelectionScreen(),
                                ),
                              );
                            },
                          ),
                          _buildActionButton(
                            icon: Icons.edit_note,
                            label: 'แก้ไขข้อมูล',
                            color: Colors.orange.shade700,
                            onPressed: () {
                              _showEditDialog(context, pet);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, List<Widget> valueWidgets) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[400],
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          Row(children: valueWidgets),
        ],
      ),
    );
  }

  // ✅ แก้แล้ว: ใช้ string interpolation ถูกต้อง
  String _getEmotionLottieFile(String petAsset, int happinessLevel) {
    if (happinessLevel >= 70) {
      return '${petAsset}_happy.json';
    } else if (happinessLevel >= 30) {
      return '${petAsset}_concerned.json';
    } else {
      return '${petAsset}_sleeping.json';
    }
  }

  Widget _buildHappinessSection(String petAsset, int level) {
    final emotionFile = _getEmotionLottieFile(petAsset, level);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ระดับความสุข',
              style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                Lottie.asset(
                  'assets/lottie/$emotionFile',
                  width: 24,
                  height: 24,
                  repeat: false,
                ),
                const SizedBox(width: 6),
                Text(
                  '$level%',
                  style: TextStyle(
                    color: level > 70
                        ? Colors.green.shade300
                        : level > 30
                            ? Colors.orange.shade300
                            : Colors.red.shade300,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Happiness Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: level / 100,
            backgroundColor: Colors.grey[800],
            color: level > 70
                ? Colors.green.shade400
                : level > 30
                    ? Colors.orange.shade400
                    : Colors.red.shade400,
            minHeight: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 16)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        elevation: 4,
        shadowColor: Colors.black.withOpacity(0.2),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, PetProfile currentPet) async {
    final nameController = TextEditingController(text: currentPet.name);
    final speciesController = TextEditingController(text: currentPet.species);
    final dobController = TextEditingController(text: currentPet.dateOfBirth);
    final happinessController =
        TextEditingController(text: currentPet.happinessLevel.toString());

    bool _isSaving = false;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('✏️ แก้ไขข้อมูลสัตว์เลี้ยง'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'ชื่อ *'),
                  textInputAction: TextInputAction.next,
                ),
                TextField(
                  controller: speciesController,
                  decoration: const InputDecoration(labelText: 'สายพันธุ์ *'),
                  textInputAction: TextInputAction.next,
                ),
                TextField(
                  controller: dobController,
                  decoration: const InputDecoration(
                    labelText: 'วันเกิด (เช่น 05.08.2022) *',
                  ),
                  textInputAction: TextInputAction.next,
                ),
                TextField(
                  controller: happinessController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'ระดับความสุข (0–100) *',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: _isSaving
                  ? null
                  : () async {
                      setState(() => _isSaving = true);

                      final newName = nameController.text.trim();
                      final newSpecies = speciesController.text.trim();
                      final newDob = dobController.text.trim();
                      final newHappiness =
                          int.tryParse(happinessController.text.trim()) ?? 85;

                      if (newName.isEmpty || newSpecies.isEmpty || newDob.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('กรุณากรอกข้อมูลให้ครบถ้วน')),
                        );
                        setState(() => _isSaving = false);
                        return;
                      }

                      if (newHappiness < 0 || newHappiness > 100) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('ระดับความสุขต้องอยู่ระหว่าง 0–100')),
                        );
                        setState(() => _isSaving = false);
                        return;
                      }

                      // ✅ แก้แล้ว: ใช้ constructor แทน copyWith
                      final updatedPet = PetProfile(
                        id: currentPet.id,
                        name: newName,
                        species: newSpecies,
                        gender: currentPet.gender,
                        dateOfBirth: newDob,
                        happinessLevel: newHappiness,
                        petAsset: currentPet.petAsset,
                      );

                      await DatabaseHelper().updatePet(updatedPet.toMap());

                      // รีโหลดข้อมูล
                      setState(() {
                        _loadPet = _loadSelectedPet();
                      });

                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ บันทึกข้อมูลเรียบร้อย!')),
                      );
                    },
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('บันทึก'),
            ),
          ],
        );
      },
    );
  }
}