import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:server_core/server_core.dart';

/// t3cine: mudar a senha da conta do Jellyfin (o Moonfin só o faz em servidores Silo).
Future<void> mostrarMudarSenha(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _MudarSenha());

/// `null` se correu bem, senão a mensagem para a pessoa.
Future<String?> mudarSenha(String atual, String nova) async {
  if (nova.length < 6) return 'A senha nova tem de ter pelo menos 6 caracteres.';
  if (!GetIt.instance.isRegistered<MediaServerClient>()) return 'Sem sessão.';
  final c = GetIt.instance<MediaServerClient>();
  final token = c.accessToken, uid = c.userId;
  if (token == null || token.isEmpty || uid == null || uid.isEmpty) return 'Sem sessão.';
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final base = c.baseUrl.endsWith('/') ? c.baseUrl.substring(0, c.baseUrl.length - 1) : c.baseUrl;
    final req = await http.postUrl(Uri.parse('$base/Users/$uid/Password'));
    req.headers
      ..set('X-Emby-Token', token)
      ..contentType = ContentType.json;
    req.write(jsonEncode({'CurrentPw': atual, 'NewPw': nova}));
    final res = await req.close().timeout(const Duration(seconds: 15));
    await res.drain<void>();
    if (res.statusCode >= 200 && res.statusCode < 300) return null;
    if (res.statusCode == 401 || res.statusCode == 403) return 'A senha atual não está certa.';
    return 'Não deu para mudar a senha (erro ${res.statusCode}).';
  } catch (_) {
    return 'Sem ligação ao t3cine. Tenta de novo.';
  } finally {
    http.close(force: true);
  }
}

class _MudarSenha extends StatefulWidget {
  const _MudarSenha();

  @override
  State<_MudarSenha> createState() => _MudarSenhaState();
}

class _MudarSenhaState extends State<_MudarSenha> {
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _repetir = TextEditingController();
  String? _erro;
  bool _ocupado = false;

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    _repetir.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nova.text != _repetir.text) {
      setState(() => _erro = 'As duas senhas novas não são iguais.');
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    final erro = await mudarSenha(_atual.text, _nova.text);
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Senha mudada.')));
      return;
    }
    setState(() {
      _ocupado = false;
      _erro = erro;
    });
  }

  Widget _campo(TextEditingController c, String rotulo, {bool foco = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          autofocus: foco,
          obscureText: true,
          enabled: !_ocupado,
          decoration: InputDecoration(labelText: rotulo),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mudar senha'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _campo(_atual, 'Senha atual', foco: true),
            _campo(_nova, 'Senha nova'),
            _campo(_repetir, 'Repetir a senha nova'),
            if (_erro != null)
              Text(_erro!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _ocupado ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: _ocupado ? null : _guardar, child: const Text('Guardar')),
      ],
    );
  }
}
