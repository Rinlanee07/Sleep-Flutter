// // lib/widgets/app_background_with_gif.dart
// import 'dart:ui';
// import 'package:flutter/material.dart';

// /// พื้นหลังแบบใช้ GIF animation
// /// ใช้แทน AppBackground เมื่อต้องการพื้นหลังเป็น GIF
// class AppBackgroundWithGif extends StatelessWidget {
//   final Widget child;
//   final double blurAmount;
//   final String gifPath; // path ของไฟล์ GIF

//   const AppBackgroundWithGif({
//     super.key,
//     required this.child,
//     this.blurAmount = 5.0, // ใช้ blur น้อยกว่าเพื่อให้เห็น GIF ชัดขึ้น
//     this.gifPath = 'assets/animations/twinkle stars.gif', // default path
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         // GIF พื้นหลัง
//         Image.asset(
//           gifPath,
//           fit: BoxFit.cover,
//           errorBuilder: (context, error, stackTrace) {
//             // ถ้าไม่เจอไฟล์ ให้แสดงสีพื้นหลังแทน
//             return Container(
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                   begin: Alignment.topCenter,
//                   end: Alignment.bottomCenter,
//                   colors: [
//                     Color(0xFF0A1128),
//                     Color(0xFF001F54),
//                   ],
//                 ),
//               ),
//             );
//           },
//         ),

//         // Overlay สีเข้มเพื่อให้ content อ่านง่าย
//         Container(
//           color: Colors.black.withOpacity(0.3),
//         ),

//         // BackdropFilter เบลอเบาๆ
//         BackdropFilter(
//           filter: ImageFilter.blur(
//             sigmaX: blurAmount,
//             sigmaY: blurAmount,
//           ),
//           child: Container(
//             color: Colors.transparent,
//           ),
//         ),

//         // เนื้อหาจริง
//         child,
//       ],
//     );
//   }
// }
