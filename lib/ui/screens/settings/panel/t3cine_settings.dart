part of '../settings_side_panel.dart';

// t3cine: Definições reduzidas — conta, áudio e legendas, sobre.
List<_SettingsCategory> _t3cineCategories(
  BuildContext context,
  AppLocalizations l10n, {
  required bool showAdmin,
  required _SettingsCategory? admin,
  required VoidCallback fecharPainel,
}) {
  return [
    ?(showAdmin ? admin : null),
    _SettingsCategory(
      'Conta',
      'Mudar senha e terminar sessão',
      () => _SettingsEntryListScreen(
        title: 'Conta',
        entries: [
          _PanelEntry(
            icon: Icons.password,
            title: 'Mudar senha',
            subtitle: 'Escolhe uma senha nova para entrar no t3cine',
            onTap: () => unawaited(mostrarMudarSenha(context)),
          ),
          _PanelEntry(
            icon: Icons.logout,
            title: l10n.signOut,
            subtitle: 'Sai desta conta neste aparelho',
            onTap: () => unawaited(_t3cineSair(context, fecharPainel)),
          ),
        ],
      ),
      preview: false,
    ),
    _SettingsCategory(
      'Áudio e legendas',
      'Idioma do áudio e legendas',
      () => const _T3cineLeituraScreen(),
      preview: false,
    ),
    _SettingsCategory(
      l10n.aboutTitle,
      l10n.settingsAboutSubtitle,
      () => const _AboutCategoryScreen(),
      preview: false,
    ),
  ];
}

Future<void> _t3cineSair(BuildContext context, VoidCallback fecharPainel) async {
  await GetIt.instance<SessionRepository>().signOutSiloAccount();
  if (!context.mounted) return;
  fecharPainel();
  context.navigateTopLevel(Destinations.serverSelect);
}

class _T3cineLeituraScreen extends StatelessWidget {
  const _T3cineLeituraScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: buildSettingsAppBar(context, const Text('Áudio e legendas')),
      body: ListView(
        children: [
          adaptiveListSection(
            children: [
              StringPickerPreferenceTile(
                preference: UserPreferences.defaultAudioLanguage,
                title: l10n.defaultAudioLanguage,
                icon: Icons.language,
                options: {
                  'auto': l10n.autoServerDefault,
                  'originallanguage': l10n.originalLanguageLabel,
                  ...supportedLanguageOptions,
                },
              ),
              _TvSettingsListTile(
                leading: const Icon(Icons.subtitles),
                title: Text(l10n.subtitles),
                subtitle: Text(l10n.defaultSubtitleLanguage),
                onTap: () => context.pushSettingsScreen(const SubtitleSettingsScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
