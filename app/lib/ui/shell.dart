import 'package:flutter/material.dart';

import 'home_page.dart';
import 'news_page.dart';
import 'own_page.dart';
import 'owe_page.dart';
import 'spent_page.dart';
import 'tax_page.dart';

/// The six tabs along the bottom, as in the web version.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;

  static const _pages = <Widget>[HomePage(), SpentPage(), OwePage(), OwnPage(), TaxPage(), NewsPage()];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: index, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Spent'),
            NavigationDestination(icon: Icon(Icons.credit_card_outlined), selectedIcon: Icon(Icons.credit_card), label: 'Owe'),
            NavigationDestination(icon: Icon(Icons.account_balance_outlined), selectedIcon: Icon(Icons.account_balance), label: 'Own'),
            NavigationDestination(icon: Icon(Icons.percent_outlined), selectedIcon: Icon(Icons.percent), label: 'Tax'),
            NavigationDestination(icon: Icon(Icons.public_outlined), selectedIcon: Icon(Icons.public), label: 'News'),
          ],
        ),
      );
}
