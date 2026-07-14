import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/core/services/gemini_service.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';
import 'package:nomadledger/presentation/screens/settings/ai_settings_screen.dart';

class AdvisorScreen extends ConsumerStatefulWidget {
  const AdvisorScreen({super.key});

  @override
  ConsumerState<AdvisorScreen> createState() => _AdvisorScreenState();
}

class _AdvisorScreenState extends ConsumerState<AdvisorScreen> with SingleTickerProviderStateMixin {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    _msgCtrl.clear();
    ref.read(chatMessagesProvider.notifier).sendMessage(text);
    _scrollDown();
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);
    final apiKeyAsync = ref.watch(apiKeyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Educación Financiera IA'),
        actions: [
          if (messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Nueva conversación',
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Nueva conversación'),
                  content: const Text('¿Limpiar el historial de chat?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                    FilledButton(
                      onPressed: () {
                        ref.read(chatMessagesProvider.notifier).clearChat();
                        Navigator.pop(context);
                      },
                      child: const Text('Limpiar'),
                    ),
                  ],
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showKeyDialog(context),
            tooltip: 'Configurar API Key',
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.chat_outlined), text: 'Asesor'),
            Tab(icon: Icon(Icons.school_outlined), text: 'Aprende'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (apiKeyAsync.value == null || (apiKeyAsync.value?.isEmpty ?? true))
            _ApiKeyBanner(onConfigure: () => _showKeyDialog(context)),          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // --- TAB 1: CHAT ---
                Column(
                  children: [
                    Expanded(
                      child: messages.isEmpty
                          ? _EmptyChat(onTap: _send)
                          : ListView.builder(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.all(16),
                              itemCount: messages.length,
                              itemBuilder: (_, i) => _ChatBubble(message: messages[i]),
                            ),
                    ),
                    _ChatInput(
                      controller: _msgCtrl,
                      onSend: () => _send(_msgCtrl.text),
                    ),
                  ],
                ),
                // --- TAB 2: EDUCATIONAL TOPICS ---
                _EducationTab(onTopicSelected: (topic) {
                  _tabCtrl.animateTo(0);
                  _send(topic);
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showKeyDialog(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AiSettingsScreen()),
    ).then((_) => ref.invalidate(apiKeyProvider));
  }
}

// ─── API Key banner ──────────────────────────────────────────────────────────

class _ApiKeyBanner extends StatelessWidget {
  final VoidCallback onConfigure;
  const _ApiKeyBanner({required this.onConfigure});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.orange.withValues(alpha: 0.15),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Colors.orange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'API key no configurada — toca el ícono de ajustes',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onConfigure, child: const Text('Configurar')),
        ],
      ),
    );
  }
}

// ─── Empty chat / suggestions ─────────────────────────────────────────────────

class _EmptyChat extends StatelessWidget {
  final ValueChanged<String> onTap;
  const _EmptyChat({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suggestions = [
      '¿Cuánto debería ahorrar cada mes según mis ingresos?',
      'Analiza mis gastos y dime cómo mejorar',
      'Explícame la regla del 50/30/20',
      '¿Cómo construyo un fondo de emergencia?',
      '¿Cómo reducir mis deudas eficientemente?',
      '¿Qué es el interés compuesto y cómo aprovecharlo?',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          CircleAvatar(
            radius: 40,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(Icons.school, size: 40, color: theme.colorScheme.onPrimaryContainer),
          ),
          const SizedBox(height: 16),
          Text('FinBot', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            'Tu asesor financiero personal.\nPregúntame sobre tus finanzas o aprende conceptos clave.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sugerencias',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          ...suggestions.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => onTap(s),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb_outline, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(s, style: theme.textTheme.bodyMedium)),
                      Icon(Icons.chevron_right, size: 18, color: theme.colorScheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Education tab ────────────────────────────────────────────────────────────

class _EducationTab extends StatelessWidget {
  final ValueChanged<String> onTopicSelected;
  const _EducationTab({required this.onTopicSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final topics = [
      _Topic(
        icon: Icons.savings_outlined,
        color: Colors.green,
        title: 'Ahorro e Inversión',
        items: [
          'Explícame el interés compuesto con un ejemplo',
          '¿Qué son los fondos indexados y cómo empezar?',
          '¿Cuánto debería tener en un fondo de emergencia?',
          'Diferencia entre ahorro e inversión',
        ],
      ),
      _Topic(
        icon: Icons.credit_card_outlined,
        color: Colors.red,
        title: 'Manejo de Deudas',
        items: [
          'Método avalancha vs método bola de nieve para deudas',
          '¿Cómo afecta la tasa de interés a mis deudas?',
          '¿Cuándo es conveniente usar tarjeta de crédito?',
          'Cómo salir de deudas con bajo ingreso',
        ],
      ),
      _Topic(
        icon: Icons.pie_chart_outline,
        color: Colors.blue,
        title: 'Presupuesto Personal',
        items: [
          'Explícame la regla 50/30/20 con mi situación',
          '¿Cómo armar un presupuesto mensual paso a paso?',
          'Qué hacer si gasto más de lo que gano',
          'Cómo identificar gastos hormiga',
        ],
      ),
      _Topic(
        icon: Icons.flight_outlined,
        color: Colors.orange,
        title: 'Finanzas para Viajeros',
        items: [
          'Cómo presupuestar un viaje largo o sabbatical',
          'Manejo de dinero en múltiples monedas',
          '¿Qué son los seguros de viaje y necesito uno?',
          'Finanzas para nómadas digitales: impuestos y pagos',
        ],
      ),
      _Topic(
        icon: Icons.trending_up_outlined,
        color: Colors.purple,
        title: 'Conceptos Financieros',
        items: [
          '¿Qué es el patrimonio neto y cómo calcularlo?',
          'Explícame qué es la inflación y cómo protegerme',
          '¿Qué es la diversificación de inversiones?',
          'Diferencia entre activos y pasivos en finanzas personales',
        ],
      ),
      _Topic(
        icon: Icons.psychology_outlined,
        color: Colors.teal,
        title: 'Psicología del Dinero',
        items: [
          '¿Por qué es tan difícil ahorrar aunque gane bien?',
          'Cómo cambiar hábitos financieros negativos',
          'El sesgo del presente y las finanzas personales',
          'Cómo establecer metas financieras realistas',
        ],
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Toca un tema para hablar con FinBot',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        ...topics.map((t) => _TopicCard(topic: t, onSelected: onTopicSelected)),
      ],
    );
  }
}

class _Topic {
  final IconData icon;
  final Color color;
  final String title;
  final List<String> items;
  const _Topic({required this.icon, required this.color, required this.title, required this.items});
}

class _TopicCard extends StatefulWidget {
  final _Topic topic;
  final ValueChanged<String> onSelected;
  const _TopicCard({required this.topic, required this.onSelected});

  @override
  State<_TopicCard> createState() => _TopicCardState();
}

class _TopicCardState extends State<_TopicCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: widget.topic.color.withValues(alpha: 0.15),
              child: Icon(widget.topic.icon, color: widget.topic.color, size: 20),
            ),
            title: Text(widget.topic.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            ...widget.topic.items.map(
              (item) => ListTile(
                dense: true,
                leading: Icon(Icons.chevron_right, size: 18, color: theme.colorScheme.primary),
                title: Text(item, style: theme.textTheme.bodyMedium),
                onTap: () => widget.onSelected(item),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}

// ─── Chat bubble ──────────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final time = DateFormat('HH:mm').format(message.timestamp);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CircleAvatar(
                radius: 14,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(Icons.school, size: 16, color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                  bottomRight: isUser ? Radius.zero : const Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    message.text,
                    style: TextStyle(
                      color: isUser ? theme.colorScheme.onPrimary : null,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 10,
                      color: isUser
                          ? theme.colorScheme.onPrimary.withValues(alpha: 0.6)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: CircleAvatar(radius: 14, child: Icon(Icons.person, size: 16)),
            ),
        ],
      ),
    );
  }
}

// ─── Chat input ───────────────────────────────────────────────────────────────

class _ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _ChatInput({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              maxLines: null,
              decoration: InputDecoration(
                hintText: 'Pregunta sobre finanzas...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                filled: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onSend,
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(16),
            ),
            child: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
