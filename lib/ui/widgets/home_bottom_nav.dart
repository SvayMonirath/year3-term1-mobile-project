import 'package:flutter/material.dart';

class HomeBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onQuickAdd;

  const HomeBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        child: Material(
          color: const Color(0xFF242424),
          borderRadius: BorderRadius.circular(36),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                _navigationItem(
                  0,
                  Icons.home_outlined,
                  Icons.home,
                  'Home',
                ),
                _navigationItem(
                  1,
                  Icons.menu_book_outlined,
                  Icons.menu_book,
                  'Courses',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0xFFCEDD80),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      tooltip: 'Quick add',
                      onPressed: onQuickAdd,
                      color: const Color(0xFF242424),
                      icon: const Icon(Icons.add),
                      iconSize: 28,
                      constraints: const BoxConstraints(
                        minWidth: 52,
                        minHeight: 52,
                      ),
                    ),
                  ),
                ),
                _navigationItem(
                  2,
                  Icons.history_outlined,
                  Icons.history,
                  'History',
                ),
                _navigationItem(
                  3,
                  Icons.settings_outlined,
                  Icons.settings,
                  'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navigationItem(
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final selected = currentIndex == index;
    final color = selected ? const Color(0xFF242424) : const Color(0xFFE2E2E2);
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: Material(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () => onSelect(index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(selected ? selectedIcon : icon, size: 23, color: color),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
