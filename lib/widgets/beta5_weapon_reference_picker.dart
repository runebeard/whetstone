import 'package:flutter/material.dart';

import '../content/beta5_weapon_reference.dart';
import '../models/weapon.dart';

class Beta5WeaponReferencePicker extends StatefulWidget {
  const Beta5WeaponReferencePicker({super.key});

  @override
  State<Beta5WeaponReferencePicker> createState() =>
      _Beta5WeaponReferencePickerState();
}

class _Beta5WeaponReferencePickerState
    extends State<Beta5WeaponReferencePicker> {
  String query = '';
  String? category;

  Future<void> preview(String name) async {
    final data = beta5WeaponReferenceData[name]!;
    final weapon = beta5ReferenceWeapon(name);
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name),
        content: SingleChildScrollView(
          child: Text(
            [
              '${data['damage']} · ${beta5WeaponCategoryLabel(data['category'] as String)}',
              if (data['range'] case final String range) range,
              if ((data['properties'] as List).isNotEmpty)
                'Properties: ${(data['properties'] as List).join(', ')}',
              if (data['masteryProperty'] case final String mastery)
                'Mastery property: $mastery. This does not grant mastery training.',
              if (data['ammunitionType'] case final String ammo)
                'Ammunition: $ammo. Choose your matching inventory stack in the editor.',
              if (weapon == null)
                'Fixed damage reference only. The weapon editor does not yet support this damage formula; resolve it at the table.'
              else
                'Using details replaces your new-weapon draft. Set your base attack modifier, add applicable ability or item bonuses to damage, and review Strength use before saving. Automatic class bonuses are added when you roll.',
              'SRD 5.2.1 · Wizards of the Coast LLC · CC BY 4.0 · https://www.dndbeyond.com/srd · https://creativecommons.org/licenses/by/4.0/',
            ].join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          if (weapon != null)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Use weapon details'),
            ),
        ],
      ),
    );
    if (mounted && selected == true) Navigator.pop(context, weapon);
  }

  @override
  Widget build(BuildContext context) {
    final names = beta5WeaponReferenceData.keys.where((name) {
      final data = beta5WeaponReferenceData[name]!;
      return (category == null || data['category'] == category) &&
          '$name ${(data['properties'] as List).join(' ')}'
              .toLowerCase()
              .contains(query.trim().toLowerCase());
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Beta 5 weapon reference')),
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '39 original SRD weapon entries. Reference dice exclude character ability and item bonuses. Fixed-damage entries are reference only.',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      key: const ValueKey('reference-weapon-search'),
                      decoration: const InputDecoration(
                        labelText: 'Search weapon or property',
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Weapon category',
                      ),
                      items: [
                        const DropdownMenuItem(child: Text('All categories')),
                        for (final choice in WeaponCategory.values)
                          DropdownMenuItem(
                            value: choice.name,
                            child: Text(choice.label),
                          ),
                        const DropdownMenuItem(
                          value: 'unarmed',
                          child: Text('Unarmed'),
                        ),
                      ],
                      onChanged: (value) => setState(() => category = value),
                    ),
                  ),
                  Text(
                    '${names.length} ${names.length == 1 ? 'weapon' : 'weapons'}',
                  ),
                ],
              ),
            ),
            SliverList.builder(
              itemCount: names.length,
              itemBuilder: (context, index) {
                final name = names[index];
                final data = beta5WeaponReferenceData[name]!;
                return ListTile(
                  title: Text(name),
                  subtitle: Text(
                    '${data['damage']} · ${beta5WeaponCategoryLabel(data['category'] as String)}',
                  ),
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    preview(name);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
