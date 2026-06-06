import 'package:flutter/material.dart';
import '../../models/ride_model.dart';
import '../../models/driver_model.dart';

class RideDispatchCard extends StatelessWidget {
  final RideModel ride;
  final List<DriverModel> drivers;
  final Function(String) onAssign;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const RideDispatchCard({
    super.key,
    required this.ride,
    required this.drivers,
    required this.onAssign,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Log de Auditoria solicitado pelo usuário

    
    final theme = Theme.of(context);
    
    // Determine colors and icons based on service type
    final type = ride.serviceType.toLowerCase();
    final Color serviceColor;
    final IconData serviceIcon;
    final String serviceName;

    if (type.contains('coleta')) {
      serviceColor = const Color(0xFFDD6B20); // Orange
      serviceIcon = Icons.store_rounded;
      serviceName = 'Coleta';
    } else if (type.contains('serviço') || type.contains('servico')) {
      serviceColor = const Color(0xFF38A169); // Green
      serviceIcon = Icons.build_rounded;
      serviceName = 'Serviço';
    } else {
      serviceColor = const Color(0xFF3182CE); // Blue (Default: Entrega)
      serviceIcon = Icons.local_shipping_rounded;
      serviceName = 'Entrega';
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: 280,
        maxWidth: 360,
      ),
      child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: serviceColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. HEADER (Solid Color Highlight Bar)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: serviceColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(serviceIcon, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      serviceName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Motorista:',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          
          // 2. BODY CONTENT
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Client Name
                Row(
                  children: [
                    Icon(Icons.person_rounded, size: 18, color: serviceColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (ride.clientName ?? 'Cliente não informado').toUpperCase(),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 26, top: 2),
                  child: Text(
                    'Motorista: ${ride.driverFullName}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ride.driverId != null ? serviceColor : Colors.green,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 16),

                // Pickup Address
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on_rounded, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          (ride.pickupAddress ?? 'Sem endereço').toUpperCase(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                
                // Observations
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OBSERVAÇÕES:',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: serviceColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (ride.observations ?? 'Sem observação').toUpperCase(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Driver Assignment Dropdown
                Text(
                  'ATRIBUIR MOTORISTA:',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFFDD6B20),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFDD6B20).withValues(alpha: 0.4)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      isExpanded: true,
                      isDense: true,
                      value: drivers.any((d) => d.id == ride.driverId) ? ride.driverId : null,
                      hint: const Text(
                        'Nenhum Motorista', 
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFDD6B20))
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Nenhum Motorista', style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
                        ),
                        ...drivers.map((d) {
                          return DropdownMenuItem<String?>(
                            value: d.id,
                            child: Text(d.fullName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        if (val != ride.driverId && val != null) {
                          onAssign(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // 3. FOOTER ACTIONS
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_note_rounded, size: 24),
                  color: const Color(0xFF3182CE),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_rounded, size: 22),
                  color: const Color(0xFFE53E3E),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}
