import 'package:flutter/material.dart';

class PlaceholderPage extends StatelessWidget {
  final String title;
  const PlaceholderPage(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      '$title : bientôt',
      style: Theme.of(context).textTheme.headlineMedium,
    ),
  );
}
