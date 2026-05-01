import 'package:flutter/material.dart';
import '../../../core/utils/responsive_layout.dart';
import '../controllers/dashboard_controller.dart';
import '../models/ride_model.dart';
import 'widgets/ride_dispatch_card.dart';
import 'widgets/create_ride_dialog.dart';
import '../../settings/controllers/settings_controller.dart';
import '../../settings/views/settings_page.dart';
import 'map_page.dart';

/// Main page for the V10 Dashboard.
/// Displays real-time metrics and the list of active/pending rides.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardController _controller = DashboardController();
  final SettingsController _settingsController = SettingsController();
  int _selectedIndex = 0;

  /// Sidebar menu configuration.
  static const List<_SidebarItem> _menuItems = [
    _SidebarItem(icon: Icons.dashboard_rounded, label: 'Dashboard'),
    _SidebarItem(icon: Icons.map_rounded, label: 'Mapa'),
    _SidebarItem(icon: Icons.local_shipping_rounded, label: 'Entregas'),
    _SidebarItem(icon: Icons.people_rounded, label: 'Motoristas'),
    _SidebarItem(icon: Icons.bar_chart_rounded, label: 'Relatórios'),
    _SidebarItem(icon: Icons.settings_rounded, label: 'Configurações'),
  ];

  @override
  void initState() {
    super.initState();
    // Start listening to real-time updates and fetch drivers list.
    _controller.startListeningRides();
    _controller.fetchDrivers();
  }

  @override
  void dispose() {
    // Clean up resources and cancel subscriptions.
    _controller.dispose();
    _settingsController.dispose();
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
                  color: colorScheme.outlineVariant.withValues(alpha: 0.3),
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
                                ? colorScheme.primary.withValues(alpha: 0.1)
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
                                    : colorScheme.onSurface.withValues(alpha: 0.5),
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
                                      : colorScheme.onSurface.withValues(alpha: 0.7),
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

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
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
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid() {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isTablet = ResponsiveLayout.isTablet(context);
    
    int crossAxisCount = 3; // Standard for desktop
    if (isTablet) crossAxisCount = 2;
    if (ResponsiveLayout.isMobile(context)) crossAxisCount = 1;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: isDesktop ? 2.5 : 3.0,
      children: [
        _buildKpiCard(
          title: 'Total de Corridas',
          value: (_controller.totalRides).toString(),
          icon: Icons.local_shipping_rounded,
          iconColor: const Color(0xFF3182CE),
          iconBgColor: const Color(0xFF3182CE).withValues(alpha: 0.1),
        ),
        _buildKpiCard(
          title: 'Concluídas',
          value: (_controller.completedRides).toString(),
          icon: Icons.check_circle_rounded,
          iconColor: const Color(0xFF38A169),
          iconBgColor: const Color(0xFF38A169).withValues(alpha: 0.1),
        ),
        _buildKpiCard(
          title: 'Com Falha',
          value: (_controller.failedRides).toString(),
          icon: Icons.error_rounded,
          iconColor: const Color(0xFFE53E3E),
          iconBgColor: const Color(0xFFE53E3E).withValues(alpha: 0.1),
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Barra lateral de status (Fake Border)
              Container(
                width: 4,
                color: info.color,
              ),
              // Conteúdo do Card
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Ícone de status
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: info.color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(info.icon, color: info.color, size: 20),
                      ),
                      const SizedBox(width: 16),

                      // Endereço + motorista + erro
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ride.pickupAddress ?? 'Endereço não informado',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Flexible(
                              child: ride.status == 'pending'
                                  ? DropdownButtonHideUnderline(
                                      child: DropdownButton<String?>(
                                        isDense: true,
                                        isExpanded: true,
                                        value: ride.driverId,
                                        hint: Text(
                                          'Motorista...',
                                          style: theme.textTheme.bodyLarge?.copyWith(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFFDD6B20),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        items: [
                                          const DropdownMenuItem<String?>(
                                            value: null,
                                            child: Text('Nenhum', style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
                                          ),
                                          ..._controller.drivers
                                              .where((d) => d['is_company_driver'] == false)
                                              .map((d) {
                                            final name = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
                                            return DropdownMenuItem<String?>(
                                              value: d['id']?.toString(),
                                              child: Text(name, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                                            );
                                          }),
                                        ],
                                        onChanged: (driverId) async {
                                          if (driverId == ride.driverId) return;
                                          if (driverId != null) {
                                            final ok = await _controller.assignDriver(ride.id, driverId);
                                            if (!mounted) return;
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(ok ? 'Motorista selecionado!' : 'Erro ao selecionar.'),
                                                backgroundColor: ok ? const Color(0xFF3182CE) : const Color(0xFFE53E3E),
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    )
                                  : Text(
                                      ride.driverFullName,
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                            ),
                            if (hasFailed) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, size: 13, color: Color(0xFFE53E3E)),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      ride.failureReason ?? 'Erro desconhecido',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFFE53E3E), fontWeight: FontWeight.w500),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Valor + badge
                      Flexible(
                        flex: 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              ride.driverValue > 0
                                  ? 'R\$ ${ride.driverValue.toStringAsFixed(2)}'
                                  : 'Empresa',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontSize: ride.driverValue > 0 ? 18 : 11,
                                fontWeight: FontWeight.w800,
                                color: ride.driverValue > 0 ? null : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: info.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                              child: Text(
                                info.label, 
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: info.color),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // FORMULÁRIO DE CRIAÇÃO
  // ═══════════════════════════════════════════════════════
  void _showCreateRideDialog() {
    if (ResponsiveLayout.isMobile(context)) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => CreateRideDialog(
          controller: _controller,
          settingsController: _settingsController,
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => CreateRideDialog(
          controller: _controller,
          settingsController: _settingsController,
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════
  // DIALOG DE ATRIBUIÇÃO DE MOTORISTA
  // ═══════════════════════════════════════════════════════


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
                Icon(Icons.cloud_off_rounded, size: 48, color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                Text(_controller.error ?? 'Erro desconhecido', style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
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
                    Text('Acompanhe suas entregas em tempo real', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 32),
                child: _buildKpiGrid(),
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
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: TextField(
                        onChanged: _controller.updateSearchQuery,
                        decoration: InputDecoration(
                          hintText: 'Buscar por endereço ou motorista...',
                          hintStyle: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.35), fontSize: 14),
                          prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary, size: 22),
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.colorScheme.primary, width: 2.0)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_controller.rides.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Center(
                    child: Text(
                      'Nenhuma corrida encontrada.', 
                      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                    ),
                  ),
                ),
              )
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
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Despacho', style: theme.textTheme.displayMedium?.copyWith(fontSize: isCompact ? 24 : 30)),
                          const SizedBox(height: 6),
                          Text('Corridas aguardando motorista (${pending.length})', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                        ],
                      ),
                    ),
                    if (pending.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: OutlinedButton.icon(
                          onPressed: _controller.sendWhatsAppReport,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF38A169),
                            side: const BorderSide(color: Color(0xFF38A169)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.share_rounded, size: 20),
                          label: const Text('WhatsApp Gestor', style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final ok = await _controller.sendAllRides();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok ? 'Todas as rotas foram enviadas!' : 'Erro ao enviar rotas.'),
                                backgroundColor: ok ? const Color(0xFF38A169) : const Color(0xFFE53E3E),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.done_all_rounded, size: 20),
                          label: const Text('Enviar Todas', style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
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
                        Icon(Icons.inbox_rounded, size: 56, color: theme.colorScheme.onSurface.withValues(alpha: 0.2)),
                        const SizedBox(height: 16),
                        Text('Nenhuma corrida pendente.', style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 32),
                  child: Wrap(
                    spacing: 16.0,
                    runSpacing: 16.0,
                    alignment: WrapAlignment.start,
                    children: pending.map((ride) {
                      return RideDispatchCard(
                        ride: ride,
                        drivers: _controller.drivers,
                        onAssign: (driverId) async {
                          final ok = await _controller.assignDriver(ride.id, driverId);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok ? 'Motorista selecionado!' : 'Erro ao selecionar.'),
                              backgroundColor: ok ? const Color(0xFF3182CE) : const Color(0xFFE53E3E),
                            ),
                          );
                        },
                        onEdit: () {
                          showDialog(
                            context: context,
                            builder: (context) => CreateRideDialog(
                              controller: _controller,
                              settingsController: _settingsController,
                              ride: ride,
                            ),
                          );
                        },
                        onDelete: () async {
                          final ok = await _controller.deleteRide(ride.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok ? 'Corrida excluída!' : 'Erro ao excluir.'),
                              backgroundColor: ok ? const Color(0xFF3182CE) : const Color(0xFFE53E3E),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  ),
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
              unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.5),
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
  // ABA MOTORISTAS
  // ═══════════════════════════════════════════════════════
  Widget _buildMotoristasTab() {
    final theme = Theme.of(context);
    final isCompact = !ResponsiveLayout.isDesktop(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoadingDrivers) {
          return const Center(child: CircularProgressIndicator());
        }

        final drivers = _controller.drivers;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(isCompact ? 20 : 32, isCompact ? 20 : 32, isCompact ? 20 : 32, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Motoristas', style: theme.textTheme.displayMedium?.copyWith(fontSize: isCompact ? 24 : 30)),
                    const SizedBox(height: 6),
                    Text('Gestão de frota e freelancers cadastrados', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                  ],
                ),
              ),
            ),
            if (drivers.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.people_outline_rounded, size: 56, color: theme.colorScheme.onSurface.withValues(alpha: 0.2)),
                        const SizedBox(height: 16),
                        Text('Nenhum motorista cadastrado.', style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 32),
                sliver: SliverList.builder(
                  itemCount: drivers.length,
                  itemBuilder: (context, index) {
                    final d = drivers[index];
                    final name = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
                    final isCompany = d['is_company_driver'] == true;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                            child: Icon(Icons.person_rounded, size: 28, color: theme.colorScheme.primary),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.isEmpty ? 'Sem Nome' : name,
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      isCompany ? Icons.business_center_rounded : Icons.person_outline_rounded,
                                      size: 14,
                                      color: isCompany ? const Color(0xFF3182CE) : const Color(0xFFDD6B20),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isCompany ? 'Motorista da Empresa' : 'Freelancer',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: isCompany ? const Color(0xFF3182CE) : const Color(0xFFDD6B20),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Configuração',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    isCompany ? 'Empresa' : 'Freelancer',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isCompany ? const Color(0xFF3182CE) : const Color(0xFFDD6B20),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Switch(
                                    value: isCompany,
                                    activeThumbColor: const Color(0xFF3182CE),
                                    onChanged: (val) async {
                                      final ok = await _controller.toggleDriverCompanyStatus(d['id'] as String, val);
                                      if (!context.mounted) return;
                                      if (ok) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Configuração de $name atualizada.'),
                                            behavior: SnackBarBehavior.floating,
                                            backgroundColor: const Color(0xFF2D3748),
                                          ),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Erro ao atualizar.'), backgroundColor: Color(0xFFE53E3E)),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  isCompany ? 'Recebe corridas diretas' : 'Recebe ofertas abertas',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontStyle: FontStyle.italic,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════
  // BODY SELECTION
  // ═══════════════════════════════════════════════════════
  Widget _buildBody() {
    Widget content;
    if (_selectedIndex == 1) {
      content = MapPage(controller: _controller);
    } else if (_selectedIndex == 3) {
      content = _buildMotoristasTab();
    } else if (_selectedIndex == 5) {
      content = SettingsPage(controller: _settingsController);
    } else {
      content = _buildTabbedContent();
    }
    return SafeArea(child: content);
  }

  // ═══════════════════════════════════════════════════════
  // SCAFFOLDS (desktop / mobile)
  // ═══════════════════════════════════════════════════════
  Widget _buildDesktop() {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('V10 Logistics Dashboard', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        actions: [
          _buildGlobalDriverFilter(),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateRideDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova Corrida'),
      ),
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildMobile() {
    String title = _menuItems[_selectedIndex].label;
    // Special case for sub-tabs if we can detect them, 
    // but for now the menu label is a good start.
    
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
        actions: [
          _buildGlobalDriverFilter(),
          const SizedBox(width: 8),
        ],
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
      body: _buildBody(),
    );
  }

  Widget _buildGlobalDriverFilter() {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final drivers = _controller.drivers;
        if (drivers.isEmpty) return const SizedBox.shrink();

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_controller.selectedDriverId != null)
              IconButton(
                tooltip: 'Limpar Filtro',
                icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                onPressed: () => _controller.updateSelectedDriver(null),
              ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: _controller.selectedDriverId,
                  hint: const Text('Todos Motoristas', style: TextStyle(fontSize: 12)),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos Motoristas'),
                    ),
                    ...drivers.map((d) {
                      final name = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
                      return DropdownMenuItem<String?>(
                        value: d['id'].toString(),
                        child: Text(name),
                      );
                    }),
                  ],
                  onChanged: (id) => _controller.updateSelectedDriver(id),
                ),
              ),
            ),
          ],
        );
      },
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
