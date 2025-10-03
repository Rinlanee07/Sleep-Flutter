import 'package:flutter/material.dart';

class MenuSection extends StatelessWidget {
  final Color backgroundColor;
  final Color peachColor;

  const MenuSection({
    super.key,
    required this.backgroundColor,
    required this.peachColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: backgroundColor,
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'MENU',
            style: TextStyle(
              fontSize: 22,
              color: Colors.white,
              fontFamily: 'Caveat',
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _MenuItem(
                      imageAsset: 'assets/7.png',
                      title: 'Sleep Tracking',
                      bgColor: peachColor,
                      onTap: () {},
                    ),
                    _MenuItem(
                      imageAsset: 'assets/9.png',
                      title: 'Sleep Statistics',
                      bgColor: peachColor,
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _MenuItem(
                      imageAsset: 'assets/8.png',
                      title: 'Sleep Mood',
                      bgColor: peachColor,
                      onTap: () {},
                    ),
                    _MenuItem(
                      imageAsset: 'assets/10.png',
                      title: 'Sleep Goals',
                      bgColor: peachColor,
                      onTap: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ในเมนู
class _MenuItem extends StatelessWidget {
  final String imageAsset;
  final String title;
  final Color bgColor;
  final void Function()? onTap;

  const _MenuItem({
    required this.imageAsset,
    required this.title,
    required this.bgColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(70),
            onTap: onTap,
            child: CircleAvatar(
              radius: 55,
              backgroundColor: bgColor,
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Image.asset(imageAsset, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontFamily: 'ComicSansMS',
            ),
          )
        ],
      ),
    );
  }
}