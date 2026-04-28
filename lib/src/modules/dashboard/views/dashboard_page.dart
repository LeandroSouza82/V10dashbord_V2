import 'package:flutter/material.dart';
import '../../../core/utils/responsive_layout.dart';
import '../controllers/dashboard_controller.dart';
import '../models/ride_model.dart';
import 'widgets/create_ride_dialog.dart';

/// Main page for the V10 Dashboard.
/// Displays real-time metrics and the list of active/pending rides.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardController _controller = DashboardController();
  int _selectedIndex = 0;

  /// Sidebar menu configuration.
  static const List<_SidebarItem> _menuItems = [
    _SidebarItem(icon: Icons.dashboard_rounded, label: 'Dashboard'),
    _SidebarItem(icon: Icons.local_shipping_rounded, label: 'Entregas'),
    _SidebarItem(icon: Icons.people_rounded, label: 'Motoristas'),
    _SidebarItem(icon: Icons.bar_chart_rounded, label: 'Relatórios'),
    _SidebarItem(icon: Icons.settings_rounded, label: 'Configurações'),
  ];

  @override
  void initState() {
    super.initState();
    // Start listening to real-time updates on page initialization.
    _controller.startListeningRides();
  }

  @override
  void dispose() {
    // Clean up resources and cancel subscriptions.
    _controller.dispose();
    super.dispose();
  }

  void _onItemSelected(int index) {
    setState(() => _selectedIndex = index);
    if (!ResponsiveLayout.isDesktop(context)) {
      Navigator.of(context).pop();
    }
  }

  // ═══════════════════════════════════════════════════════
  // SIDEBAR
  // ═══════════════════════════════════════════════════════
  /// Builds the navigation sidebar.
  /// [isDrawer] indicates if it's being rendered inside a Mobile Drawer.
  Widget _buildSidebar({bool isDrawer = false}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: isDrawer
            ? null
            : Border(
                right: BorderSide(
                  color: colorScheme.outlineVariant.withOpacity(0.3),
                ),
              ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.rocket_launch_rounded,
                      color: colorScheme.onPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'V10 Dashboard',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            // Menu items
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _menuItems.length,
                itemBuilder: (context, index) {
                  final item = _menuItems[index];
                  final isSelected = index == _selectedIndex;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _onItemSelected(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primary.withOpacity(0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.icon,
                                size: 22,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurface.withOpacity(0.5),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                item.label,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? colorScheme.primary
                                      : colorScheme.onSurface.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // KPI CARDS
  // ═══════════════════════════════════════════════════════
  /// Builds a single KPI card with title, value, and icon.
  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
  }) {
    final theme = Theme.of(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiRow() {
    return Row(
      children: [
        _buildKpiCard(
          title: 'Total de Corridas',
          value: _controller.totalRides.toString(),
          icon: Icons.local_shipping_rounded,
          iconColor: const Color(0xFF3182CE),
          iconBgColor: const Color(0xFF3182CE).withOpacity(0.1),
        ),
        const SizedBox(width: 16),
        _buildKpiCard(
          title: 'Concluídas',
          value: _controller.completedRides.toString(),
          icon: Icons.check_circle_rounded,
          iconColor: const Color(0xFF38A169),
          iconBgColor: const Color(0xFF38A169).withOpacity(0.1),
        ),
        const SizedBox(width: 16),
        _buildKpiCard(
          title: 'Com Falha',
          value: _controller.failedRides.toString(),
          icon: Icons.error_rounded,
          iconColor: const Color(0xFFE53E3E),
          iconBgColor: const Color(0xFFE53E3E).withOpacity(0.1),
        ),
      ],
    );
  }

  // Versão empilhada para mobile
  Widget _buildKpiColumn() {
    return Column(
      children: [
        Row(
          children: [
            _buildKpiCard(
              title: 'Total',
              value: _controller.totalRides.toString(),
              icon: Icons.local_shipping_rounded,
              iconColor: const Color(0xFF3182CE),
              iconBgColor: const Color(0xFF3182CE).withOpacity(0.1),
            ),
            const SizedBox(width: 12),
            _buildKpiCard(
              title: 'Concluídas',
              value: _controller.completedRides.toString(),
              icon: Icons.check_circle_rounded,
              iconColor: const Color(0xFF38A169),
              iconBgColor: const Color(0xFF38A169).withOpacity(0.1),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildKpiCard(
              title: 'Com Falha',
              value: _controller.failedRides.toString(),
              icon: Icons.error_rounded,
              iconColor: const Color(0xFFE53E3E),
              iconBgColor: const Color(0xFFE53E3E).withOpacity(0.1),
            ),
            const Spacer(),
          ],
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════
  // RIDE CARD
  // ═══════════════════════════════════════════════════════

  /// Retorna cor, ícone e label com base no status da corrida.
  ({Color color, IconData icon, String label}) _statusInfo(RideModel ride) {
    if (ride.failureReason != null) {
      return (
        color: const Color(0xFFE53E3E),
        icon: Icons.cancel_rounded,
        label: 'Falha',
      );
    }
    switch (ride.status) {
      case 'completed':
        return (
          color: const Color(0xFF38A169),
          icon: Icons.check_circle_rounded,
          label: 'Concluída',
        );
      case 'pending':
        return (
          color: const Color(0xFFDD6B20),
          icon: Icons.schedule_rounded,
          label: 'Pendente',
        );
      default:
        return (
          color: const Color(0xFF3182CE),
          icon: Icons.local_shipping_rounded,
          label: ride.status,
        );
    }
  }

  /// Builds the card representing a single ride.
  /// Shows address, driver info, status badge, and optional actions.
  Widget _buildRideCard(RideModel ride) {
    final theme = Theme.of(context);
    final info = _statusInfo(ride);
    final hasFailed = ride.failureReason != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.2),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            // ── Borda lateral colorida por status ──
            Container(width: 4, color: info.color),

            // ── Conteúdo do card ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    // Ícone de status
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: info.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(info.icon, color: info.color, size: 20),
                    ),
                    const SizedBox(width: 14),

                    // Endereço + motorista + erro
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Endereço de coleta (destaque)
                          Text(
                            ride.pickupAddress ?? 'Endereço não informado',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),

                          // Motorista com ícone
                          Row(
                            children: [
                              Icon(
                                ride.driverId == null
                                    ? Icons.person_off_rounded
                                    : Icons.person_outline_rounded,
                                size: 14,
                                color: ride.driverId == null
                                    ? const Color(0xFFDD6B20)
                                    : theme.colorScheme.onSurface.withOpacity(0.4),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  ride.driverFullName,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 12,
                                    fontWeight: ride.driverId == null ? FontWeight.w600 : FontWeight.w400,
                                    color: ride.driverId == null
                                        ? const Color(0xFFDD6B20)
                                        : theme.colorScheme.onSurface.withOpacity(0.5),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),

                          // Motivo da falha (se existir)
                          if (hasFailed) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(Icons.info_outline_rounded, size: 13, color: Color(0xFFE53E3E)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    ride.failureReason!,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFFE53E3E), fontWeight: FontWeight.w500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          // Status atual do banco
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(Icons.circle, size: 8, color: info.color),
                              const SizedBox(width: 4),
                              Text(
                                'Status: ${ride.status}',
                                style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Valor + badge + botão atribuir
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          ride.driverValue > 0
                              ? 'R\$ ${ride.driverValue.toStringAsFixed(2)}'
                              : 'Frotista / A combinar',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: ride.driverValue > 0 ? 18 : 12,
                            fontWeight: FontWeight.w800,
                            color: ride.driverValue > 0 ? null : theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: info.color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                          child: Text(info.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: info.color)),
                        ),
                        // Botão atribuir (qualquer card sem motorista)
                        if (ride.driverId == null) ...[
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () => _showAssignDriverDialog(ride.id),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDD6B20).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFDD6B20).withOpacity(0.4)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.person_add_alt_1_rounded, size: 12, color: Color(0xFFDD6B20)),
                                  SizedBox(width: 4),
                                  Text('Atribuir', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFFDD6B20))),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // FORMULÁRIO DE CRIAÇÃO
  // ═══════════════════════════════════════════════════════
  void _showCreateRideDialog() {
    showDialog(
      context: context,
      builder: (_) => CreateRideDialog(controller: _controller),
    );
  }

  // ═══════════════════════════════════════════════════════
  // DIALOG DE ATRIBUIÇÃO DE MOTORISTA
  // ═══════════════════════════════════════════════════════
  void _showAssignDriverDialog(String rideId) async {
    final theme = Theme.of(context);
    List<Map<String, dynamic>>? drivers;

    try {
      drivers = await _controller.fetchDrivers();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao carregar motoristas.')),
        );
      }
      return;
    }

    if (!mounted || drivers.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return SimpleDialog(
          title: Row(
            children: [
              Icon(Icons.person_add_alt_1_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              const Text('Atribuir Motorista'),
            ],
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          children: drivers.map((d) {
            final name = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
            return SimpleDialogOption(
              onPressed: () async {
                Navigator.of(ctx).pop();
                final ok = await _controller.assignDriver(rideId, d['id'] as String);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? 'Motorista $name atribuído!' : 'Erro ao atribuir.')),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                      child: Icon(Icons.person_rounded, size: 20, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════
  // ABA GESTÃO (conteúdo principal)
  // ═══════════════════════════════════════════════════════
  Widget _buildGestaoTab() {
    final theme = Theme.of(context);
    final isCompact = !ResponsiveLayout.isDesktop(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_controller.error != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded, size: 48, color: theme.colorScheme.onSurface.withOpacity(0.3)),
                const SizedBox(height: 16),
                Text(_controller.error!, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _controller.startListeningRides,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(isCompact ? 20 : 32, isCompact ? 20 : 32, isCompact ? 20 : 32, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Visão Geral', style: theme.textTheme.displayMedium?.copyWith(fontSize: isCompact ? 24 : 30)),
                    const SizedBox(height: 6),
                    Text('Acompanhe suas entregas em tempo real', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.5))),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 32),
                child: isCompact ? _buildKpiColumn() : _buildKpiRow(),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(isCompact ? 20 : 32, 28, isCompact ? 20 : 32, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Últimas Corridas', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: TextField(
                        onChanged: _controller.updateSearchQuery,
                        decoration: InputDecoration(
                          hintText: 'Buscar por endereço ou motorista...',
                          hintStyle: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.35), fontSize: 14),
                          prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary, size: 22),
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.4))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.4))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.colorScheme.primary, width: 2.0)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_controller.rides.isEmpty)
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(32), child: Center(child: Text('Nenhuma corrida encontrada.', style: theme.textTheme.bodyLarge))))
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 32),
                sliver: SliverList.builder(
                  itemCount: _controller.rides.length,
                  itemBuilder: (context, index) => _buildRideCard(_controller.rides[index]),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════
  // ABA DESPACHO (corridas pendentes)
  // ═══════════════════════════════════════════════════════
  Widget _buildDespachoTab() {
    final theme = Theme.of(context);
    final isCompact = !ResponsiveLayout.isDesktop(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final pending = _controller.pendingRidesList;

        if (_controller.isLoading) return const Center(child: CircularProgressIndicator());

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(isCompact ? 20 : 32, isCompact ? 20 : 32, isCompact ? 20 : 32, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Despacho', style: theme.textTheme.displayMedium?.copyWith(fontSize: isCompact ? 24 : 30)),
                    const SizedBox(height: 6),
                    Text('Corridas aguardando motorista (${pending.length})', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.5))),
                  ],
                ),
              ),
            ),
            if (pending.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.inbox_rounded, size: 56, color: theme.colorScheme.onSurface.withOpacity(0.2)),
                        const SizedBox(height: 16),
                        Text('Nenhuma corrida pendente.', style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 32),
                sliver: SliverList.builder(
                  itemCount: pending.length,
                  itemBuilder: (context, index) => _buildRideCard(pending[index]),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════
  // CONTEÚDO COM ABAS
  // ═══════════════════════════════════════════════════════
  Widget _buildTabbedContent() {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: theme.colorScheme.surface,
            child: TabBar(
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.5),
              indicatorColor: theme.colorScheme.primary,
              tabs: const [
                Tab(icon: Icon(Icons.dashboard_rounded, size: 20), text: 'Gestão'),
                Tab(icon: Icon(Icons.pending_actions_rounded, size: 20), text: 'Despacho'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildGestaoTab(),
                _buildDespachoTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // SCAFFOLDS (desktop / mobile)
  // ═══════════════════════════════════════════════════════
  Widget _buildDesktop() {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateRideDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova Corrida'),
      ),
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(child: _buildTabbedContent()),
        ],
      ),
    );
  }

  Widget _buildMobile() {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _menuItems[_selectedIndex].label,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
      ),
      drawer: Drawer(
        width: 260,
        shape: const RoundedRectangleBorder(),
        child: _buildSidebar(isDrawer: true),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateRideDialog,
        child: const Icon(Icons.add_rounded),
      ),
      body: _buildTabbedContent(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobile: _buildMobile(),
      tablet: _buildMobile(),
      desktop: _buildDesktop(),
    );
  }
}

// ─── Modelo interno para itens do menu ───
class _SidebarItem {
  final IconData icon;
  final String label;

  const _SidebarItem({required this.icon, required this.label});
}
