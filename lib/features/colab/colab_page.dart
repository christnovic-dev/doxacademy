import 'package:flutter/material.dart';

import 'ideas_tab.dart';
import 'mentorship_tab.dart';
import 'projects_tab.dart';

class CollabPage extends StatelessWidget {
  final int initialTab;
  const CollabPage({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    final start = (initialTab >= 0 && initialTab <= 2) ? initialTab : 0;
    return DefaultTabController(
      length: 3,
      initialIndex: start,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Collaborer',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Mentorat'),
                Tab(text: 'Projets'),
                Tab(text: 'Boîte à idées'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [MentorshipTab(), ProjectsTab(), IdeasTab()],
            ),
          ),
        ],
      ),
    );
  }
}
