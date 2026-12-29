import 'dart:async';

import 'package:app/app/profile/profile.dart';
import 'package:app/app/profile/profile_view_model.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_profile.dart';

void main() {
  test('telefone e e-mail seguem as regras do contato do QR Code', () {
    const phones = [
      '190',
      '12',
      '+55 11 5550-1234',
      '(11) 5550.1234 ramal 2',
      '+1 555 0100 x 33',
      '\u200E+55 11 5550-1234\u202C',
      '*100#',
      '123456789012345678901',
      '12345678901234567890',
      'abc',
      '11 5550-1234 casa',
      '++55',
      '55\n11',
    ];
    const emails = [
      'ana@exemplo.com',
      'ana@exemplo.com.br',
      'a.b+c@sub.exemplo.org',
      'ana@exemplo',
      'ana@@exemplo.com',
      'ana @exemplo.com',
      '@exemplo.com',
      'ana@',
      'ana@-a.com',
      'ana@a-.com',
      'ana@exemplo.c',
      'ana@10.0.0.1',
      'ana@exemplo.com.',
      'ana@exemplo\uFF0Ecom',
      'ana@exemplo\u3164.com',
      'ana@café.com',
      'a<b>@exemplo.com',
    ];

    for (final phone in phones) {
      final qr = ContactContent.create(name: 'Ana', phone: phone);
      final profile = Profile.create(name: 'Ana', phone: phone);
      expect(profile is Ok, qr is Ok, reason: phone);
      if ((profile, qr) case (Ok(value: final a), Ok(value: final b))) {
        expect(a.phone, b.phone);
      }
    }
    for (final email in emails) {
      expect(
        Profile.create(name: 'Ana', email: email) is Ok,
        ContactContent.create(name: 'Ana', email: email) is Ok,
        reason: email,
      );
    }
    expect(minPhoneDigits, ContactContent.minPhoneDigits);
    expect(maxPhoneDigits, ContactContent.maxPhoneDigits);
  });

  test('nada é obrigatório, e o que não aparece conta como vazio', () {
    for (final name in ['', '   ', '\u200B\u3164']) {
      final result = Profile.create(name: name) as Ok<Profile>;
      expect(result.value.isEmpty, isTrue);
    }
    final trimmed =
        Profile.create(name: ' Ana ', email: ' a@exemplo.com ') as Ok<Profile>;
    expect(trimmed.value.name, 'Ana');
    expect(trimmed.value.email, 'a@exemplo.com');
  });

  test('a recusa diz os campos, e nada se mostra em texto', () {
    final result =
        Profile.create(name: 'Ana', phone: 'x', email: 'y') as Err<Profile>;

    expect((result.failure as InvalidProfile).fields, {
      ProfileField.phone,
      ProfileField.email,
    });
    const profile = Profile(name: 'Ana', phone: '190', email: 'a@exemplo.com');
    const contact = ContactData(name: 'Ana', phone: '190');
    for (final printed in [
      '$profile',
      '$contact',
      '${ProfileLoaded(profile)}',
      '${result.failure}',
    ]) {
      expect(printed, isNot(contains('Ana')));
      expect(printed, isNot(contains('190')));
    }
  });

  group('view model', () {
    late FakeProfileRepository repository;
    late ProfileViewModel store;

    setUp(() {
      repository = FakeProfileRepository(const Profile(name: 'Ana'));
      store = ProfileViewModel(repository);
    });

    test('carrega, falha e tenta de novo', () async {
      repository.broken = true;
      await store.load();
      expect(store.state, isA<ProfileUnavailable>());

      repository.broken = false;
      final states = <ProfileState>[];
      store.addListener(() => states.add(store.state));
      await Future.wait([store.load(), store.load()]);

      expect(states, [isA<ProfileLoading>(), isA<ProfileLoaded>()]);
    });

    test('recusa antes de gravar, e a falha mantém o que havia', () async {
      await store.load();
      final form = ProfileFormViewModel(store);

      expect(await form.save(name: 'Bia', phone: 'x', email: ''), isFalse);
      expect(form.invalid, {ProfileField.phone});
      expect(repository.writes, 0);
      form.edited(ProfileField.phone);
      expect(form.invalid, isEmpty);

      repository.broken = true;
      expect(await form.save(name: 'Bia', phone: '', email: ''), isFalse);
      expect(form.failure, ProfileFormFailure.save);
      expect((store.state as ProfileLoaded).profile.name, 'Ana');
      expect(await form.delete(), isFalse);
      expect(form.failure, ProfileFormFailure.delete);
      expect(repository.stored.name, 'Ana');
    });

    test('toque duplo grava uma vez, e sair no meio não estoura', () async {
      await store.load();
      final form = ProfileFormViewModel(store);
      repository.gate = Completer<void>();

      final first = form.save(name: 'Bia', phone: '', email: '');
      final second = form.save(name: 'Bia', phone: '', email: '');
      final third = form.delete();
      form.dispose();
      store.dispose();
      repository.gate!.complete();

      expect(await first, isTrue);
      expect(await second, isFalse);
      expect(await third, isFalse);
      expect(repository.writes, 1);
    });
  });
}
