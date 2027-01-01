import 'package:whetstone/models/ability.dart';
import 'package:whetstone/content/class_spells.dart';
import 'package:whetstone/models/character.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whetstone/models/built_in_class.dart';
import 'package:whetstone/screens/character_overview.dart';
import 'quick_beta_suggestions_test.dart' as builds;
import 'package:whetstone/models/character_session.dart';
import 'package:whetstone/persistence/portable_character_document.dart';
import 'draconic_spell_grants_test.dart' as helpers;
import 'quick_create_test.dart' as quick;

void main() {
  for (final type in BuiltInClass.values) {
    testWidgets(
      'Secondary ${type.label} unlocks at class 3 and a corrected split removes only its subclass',
      (tester) async {
        final primary = type == BuiltInClass.fighter
            ? BuiltInClass.rogue
            : BuiltInClass.fighter;
        final base = builds.buildSuggestion(primary, 3);
        var hero = base.copyWith(
          level: 5,
          additionalClassLevels: {type.label: 2},
        );
        var live = CharacterSession.fromCharacter(hero);
        final picker = find.byKey(
          ValueKey('advancement-subclass-${type.name}'),
        );
        Future<void> enter(int tier) async {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: CharacterOverview(
                character: hero,
                initialSession: live,
                onCharacterChanged: (v) => hero = v,
                onSessionChanged: (v) => live = v,
              ),
            ),
          );
          await tester.pumpAndSettle();
          await helpers.tap(tester, find.text('Profile'));
          await helpers.tap(tester, find.text('Advance Character'));
          await tester.enterText(
            find.byKey(const ValueKey('advancement-level')),
            '6',
          );
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          final field = find.byKey(ValueKey('advancement-class-${type.name}'));
          await quick.scrollTap(tester, field);
          await tester.enterText(field, tier.toString());
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
        }

        Future<void> save() async {
          await helpers.tap(
            tester,
            find.byKey(const ValueKey('save-advancement')),
          );
          final restored = PortableCharacterDocument.decode(
            PortableCharacterDocument(character: hero, session: live).encode(),
          );
          hero = restored.character;
          live = restored.session;
        }

        await enter(3);
        await quick.scrollTap(tester, picker);
        await helpers.tap(tester, find.text(type.basicRulesSubclass).last);
        await save();
        expect(hero.levelInClass(type.label), 3);
        expect(hero.levelInClass(primary.label), 3);
        expect(hero.subclasses, {
          primary.label: primary.basicRulesSubclass,
          type.label: type.basicRulesSubclass,
        });
        final qualified = hero;
        await enter(2);
        expect(picker, findsNothing);
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        final lost = tester.widget<Text>(
          find.byKey(const ValueKey('advancement-removed-benefits')),
        );
        expect(
          lost.data,
          contains('${type.label} · ${type.basicRulesSubclass}'),
        );
        expect(
          lost.data,
          isNot(contains('${primary.label} · ${primary.basicRulesSubclass}')),
        );
        await helpers.tap(tester, find.text('Back to choices'));
        expect(hero.levelInClass(type.label), 3);
        await save();
        expect(hero.levelInClass(type.label), 2);
        expect(hero.levelInClass(primary.label), 4);
        expect(hero.subclasses, base.subclasses);
        expect(hero.subclasses.containsKey(type.label), false);
        for (final spell in qualified.spells.where(
          (spell) => spell.isClassGrant,
        )) {
          if (!withBuiltInSpellGrants(
            hero,
          ).spells.any((s) => s.id == spell.id)) {
            expect(
              hero.spells.where((s) => s.id == spell.id),
              isEmpty,
              reason: spell.name,
            );
          }
        }
      },
    );

    testWidgets(
      'Advance ${type.label} 3 to 20: spent resources and subclass remain consistent',
      (tester) async {
        final hero = builds.buildSuggestion(type, 3);
        final state = CharacterSession.fromCharacter(hero);
        final early = type.classResources(
          3,
          charismaModifier: hero.abilityModifierFor(Ability.charisma),
          wisdomModifier: hero.abilityModifierFor(Ability.wisdom),
          subclass: type.basicRulesSubclass,
        );
        var live = CharacterSession(
          characterState: state.characterState.copyWith(
            currentHp: 2,
            temporaryHp: 4,
            resourceValues: {
              ...state.characterState.resourceValues,
              for (final pool in early) pool.id: pool.maximum - 1,
            },
          ),
          inventory: state.inventory,
          archivedInventory: const [],
        );
        var changed = hero;
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: hero,
              initialSession: live,
              onCharacterChanged: (v) => changed = v,
              onSessionChanged: (v) => live = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          '20',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
        if (type == BuiltInClass.cleric) {
          final pick = find.byWidgetPredicate(
            (w) => w is DropdownButtonFormField<BlessedStrikes>,
          );
          await quick.scrollTap(tester, pick);
          await helpers.tap(
            tester,
            find.text(BlessedStrikes.divineStrike.label).last,
          );
        }
        if (type == BuiltInClass.druid) {
          final pick = find.byWidgetPredicate(
            (w) => w is DropdownButtonFormField<ElementalFury>,
          );
          await quick.scrollTap(tester, pick);
          await helpers.tap(
            tester,
            find.text(ElementalFury.values.first.label).last,
          );
        }
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        expect(
          changed.level,
          20,
          reason: 'Check the outstanding choices for ${type.label}.',
        );
        final reopened = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: changed, session: live).encode(),
        );
        final saved = reopened.character;
        expect(saved.level, 20);
        if (type == BuiltInClass.cleric) {
          expect(saved.blessedStrikes, BlessedStrikes.divineStrike);
        }
        if (type == BuiltInClass.druid) {
          expect(saved.elementalFury, ElementalFury.values.first);
        }
        expect(saved.subclasses, hero.subclasses);
        expect(saved.proficiencyBonus, 6);
        expect(reopened.session.characterState.currentHp, 2);
        expect(reopened.session.characterState.temporaryHp, 4);
        for (final pool in type.classResources(
          20,
          charismaModifier: saved.abilityModifierFor(Ability.charisma),
          wisdomModifier: saved.abilityModifierFor(Ability.wisdom),
          subclass: type.basicRulesSubclass,
        )) {
          final matching = saved.resources.where((r) => r.id == pool.id);
          expect(matching, hasLength(1), reason: pool.name);
          expect(matching.single.maximum, pool.maximum);
          final spent = early.any((p) => p.id == pool.id) ? 1 : 0;
          expect(
            reopened.session.characterState.resourceValues[pool.id],
            pool.maximum - spent,
            reason: pool.name,
          );
        }
        for (final grant in withBuiltInSpellGrants(
          saved,
        ).spells.where((s) => s.isClassGrant)) {
          expect(
            saved.spells.where((s) => s.id == grant.id),
            hasLength(1),
            reason: grant.name,
          );
        }
        expect(saved.pendingImprovements, contains('${type.label} 4'));
      },
    );
    testWidgets(
      'Advance ${type.label} 2 to 3: subclass grants survive portable reload',
      (tester) async {
        final hero = builds.buildSuggestion(type, 2);
        final target = builds.buildSuggestion(type, 3);
        var changed = hero;
        var live = CharacterSession.fromCharacter(hero);
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterOverview(
              character: hero,
              initialSession: live,
              onCharacterChanged: (v) => changed = v,
              onSessionChanged: (v) => live = v,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await helpers.tap(tester, find.text('Profile'));
        await helpers.tap(tester, find.text('Advance Character'));
        final chooser = find.byKey(
          ValueKey('advancement-subclass-${type.name}'),
        );
        expect(chooser, findsNothing);
        await tester.enterText(
          find.byKey(const ValueKey('advancement-level')),
          '3',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await quick.scrollTap(
          tester,
          find.text('Apply level-up HP and proficiency'),
        );
        await quick.scrollTap(tester, chooser);
        await helpers.tap(tester, find.text(type.basicRulesSubclass).last);
        await helpers.tap(tester, find.byTooltip('Preview level-up'));
        expect(
          find.textContaining('${type.label} · ${type.basicRulesSubclass}'),
          findsOneWidget,
        );
        await helpers.tap(tester, find.text('Back to choices'));
        expect(hero.subclasses, isEmpty);
        await helpers.tap(
          tester,
          find.byKey(const ValueKey('save-advancement')),
        );
        final reopened = PortableCharacterDocument.decode(
          PortableCharacterDocument(character: changed, session: live).encode(),
        );
        final saved = reopened.character;
        expect(saved.level, 3);
        expect(saved.subclasses, target.subclasses);
        expect(saved.maxHp, target.maxHp);
        expect(saved.proficiencyBonus, target.proficiencyBonus);
        expect(saved.abilityScores, hero.abilityScores);
        for (final resource in target.resources) {
          final pool = saved.resources.where((r) => r.id == resource.id);
          expect(pool, hasLength(1), reason: resource.name);
          expect(pool.single.maximum, resource.maximum, reason: resource.name);
        }
        for (final spell in target.spells.where((s) => s.isClassGrant)) {
          expect(
            saved.spells.where((s) => s.id == spell.id),
            hasLength(1),
            reason: spell.name,
          );
        }
        expect(
          saved.spells.map((s) => s.id).toSet().length,
          saved.spells.length,
        );
        expect(
          saved.resources.map((r) => r.id).toSet().length,
          saved.resources.length,
        );
      },
    );
  }
}
