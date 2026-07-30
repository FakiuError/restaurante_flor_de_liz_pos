import 'dart:async';

import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/caja_activa.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/services/entradas_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class EntradasScreen extends StatefulWidget {
  final VoidCallback? onOpenProveedores;

  const EntradasScreen({
    super.key,
    this.onOpenProveedores,
  });

  @override
  State<EntradasScreen> createState() => _EntradasScreenState();
}

class _EntradasScreenState extends State<EntradasScreen> {
  static const Color _brand = Color(0xFFE4002B);
  static const Color _wine = Color(0xFF351116);
  static const Color _page = Color(0xFFF7F4F3);

  final EntradasService _service = EntradasService();
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounce;
  bool _loading = true;
  bool _loadingDetail = false;
  bool _updating = false;
  int _receiptFilter = 0;
  int _paymentFilter = 0;
  int _pageNumber = 1;
  int _totalPages = 1;
  int _total = 0;

  List<Map<String, dynamic>> _entries = [];
  Map<String, dynamic>? _selected;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _history = [];
  Map<String, dynamic> _summary = {};

  int get _userId => UsuarioActivo().id ?? 0;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries({bool preserveSelection = true}) async {
    if (_userId <= 0) {
      _showMessage('No hay un usuario activo');
      return;
    }

    setState(() => _loading = true);
    final previousId = preserveSelection ? _asInt(_selected?['id']) : 0;

    final result = await _service.listarEntradas(
      idSolicitante: _userId,
      buscar: _searchController.text.trim(),
      estadoRecepcion: _receiptFilter,
      estadoPago: _paymentFilter,
      page: _pageNumber,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      final rows = result['data'] is List
          ? (result['data'] as List)
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
          : <Map<String, dynamic>>[];

      setState(() {
        _entries = rows;
        _summary = result['summary'] is Map
            ? Map<String, dynamic>.from(result['summary'])
            : <String, dynamic>{};
        _total = _asInt(result['total']);
        final pages = _asInt(result['total_pages']);
        _totalPages = pages < 1 ? 1 : pages;
        _loading = false;
      });

      if (previousId > 0 && rows.any((row) => _asInt(row['id']) == previousId)) {
        await _selectEntry(rows.firstWhere((row) => _asInt(row['id']) == previousId));
      } else if (rows.isNotEmpty) {
        await _selectEntry(rows.first);
      } else {
        setState(() {
          _selected = null;
          _items = [];
          _history = [];
        });
      }
    } else {
      setState(() => _loading = false);
      _showMessage(result['error']?.toString() ?? 'No se pudieron cargar las entradas');
    }
  }

  Future<void> _selectEntry(Map<String, dynamic> entry) async {
    final id = _asInt(entry['id']);
    if (id <= 0) return;

    setState(() {
      _selected = entry;
      _loadingDetail = true;
    });

    final result = await _service.obtenerDetalle(
      idEntrada: id,
      idSolicitante: _userId,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _selected = result['entrada'] is Map
            ? Map<String, dynamic>.from(result['entrada'])
            : entry;
        _items = result['items'] is List
            ? (result['items'] as List)
                .whereType<Map>()
                .map((row) => Map<String, dynamic>.from(row))
                .toList()
            : [];
        _history = result['historial'] is List
            ? (result['historial'] as List)
                .whereType<Map>()
                .map((row) => Map<String, dynamic>.from(row))
                .toList()
            : [];
        _loadingDetail = false;
      });
    } else {
      setState(() => _loadingDetail = false);
      _showMessage(result['error']?.toString() ?? 'No se pudo cargar el detalle');
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), () {
      _pageNumber = 1;
      _loadEntries(preserveSelection: false);
    });
  }

  void _applySummaryFilter({
    required int receipt,
    required int payment,
  }) {
    final isAlreadySelected =
        _receiptFilter == receipt && _paymentFilter == payment;

    setState(() {
      _receiptFilter = isAlreadySelected ? 0 : receipt;
      _paymentFilter = isAlreadySelected ? 0 : payment;
      _pageNumber = 1;
    });

    _loadEntries(preserveSelection: false);
  }

  Future<String?> _requestObservation({
    required String title,
    required String message,
    bool danger = false,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              danger ? Icons.warning_amber_rounded : Icons.inventory_2_outlined,
              color: danger ? Colors.orange : _brand,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title)),
          ],
        ),
        insetPadding: AppResponsive.dialogInset(context),
        content: ConstrainedBox(
          constraints: AppResponsive.dialogConstraints(context, maxWidth: 470),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: 'Observación (opcional)',
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: _page,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: danger ? Colors.orange.shade700 : _brand,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _changeReceiptState(int target) async {
    final entry = _selected;
    if (entry == null || _updating) return;

    final current = _asInt(entry['estado_entrada']);
    final isReceive = current == 2 && target == 1;
    final isReturn = target == 3;
    final activeCashId = CajaActiva().idCaja;

    final observation = await _requestObservation(
      title: isReceive ? 'Confirmar recepción' : 'Registrar devolución',
      message: isReceive
          ? 'El inventario aumentará con todas las cantidades de esta entrada.'
          : current == 1
              ? 'El inventario disminuirá con todas las cantidades recibidas. La devolución solo continuará si existe stock suficiente.'
              : 'La entrada pendiente quedará marcada como devuelta y no modificará el inventario.',
      danger: isReturn,
    );
    if (observation == null || !mounted) return;

    setState(() => _updating = true);
    final result = await _service.actualizarEstado(
      idEntrada: _asInt(entry['id']),
      idEmpleado: _userId,
      tipo: 'recepcion',
      nuevoEstado: target,
      observacion: observation,
      idCaja: activeCashId ?? 0,
    );

    if (!mounted) return;
    setState(() => _updating = false);

    if (result['success'] == true) {
      _showMessage(
        target == 1 ? 'Entrada recibida e inventario actualizado' : 'Devolución registrada',
        success: true,
      );
      await _loadEntries();
    } else {
      _showMessage(result['error']?.toString() ?? 'No se pudo actualizar la recepción');
    }
  }

  Future<void> _changePaymentState({required bool refund}) async {
    final entry = _selected;
    if (entry == null || _updating) return;

    final activeCashId = CajaActiva().idCaja;
    if (activeCashId == null) {
      _showMessage('Activa una caja antes de registrar el ${refund ? 'reembolso' : 'pago'}');
      return;
    }

    final resultDialog = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EntryPaymentDialog(
        refund: refund,
        amount: _asDouble(entry['valor']),
        initialMethod: (entry['metodo_pago'] ?? 'efectivo').toString(),
      ),
    );
    if (resultDialog == null || !mounted) return;

    setState(() => _updating = true);
    final result = await _service.actualizarEstado(
      idEntrada: _asInt(entry['id']),
      idEmpleado: _userId,
      tipo: 'pago',
      nuevoEstado: refund ? 3 : 1,
      observacion: (resultDialog['observacion'] ?? '').toString(),
      idCaja: activeCashId,
      metodo: (resultDialog['metodo'] ?? 'efectivo').toString(),
      esCaja: resultDialog['esCaja'] == true,
    );

    if (!mounted) return;
    setState(() => _updating = false);

    if (result['success'] == true) {
      final affectsCash = result['esCaja'].toString() == '1' || result['esCaja'] == true;
      if (affectsCash) {
        _updateLocalCash(
          method: (result['metodo'] ?? '').toString(),
          amount: _asDouble(result['valor']),
          add: refund,
        );
      }

      _showMessage(refund ? 'Reembolso registrado' : 'Pago registrado', success: true);
      await _loadEntries();
    } else {
      _showMessage(result['error']?.toString() ?? 'No se pudo actualizar el pago');
    }
  }

  void _updateLocalCash({
    required String method,
    required double amount,
    required bool add,
  }) {
    final cash = CajaActiva();
    final delta = add ? amount : -amount;
    switch (method.toLowerCase()) {
      case 'efectivo':
        cash.actualizarSaldos(efectivo: cash.efectivo + delta);
        break;
      case 'nequi':
        cash.actualizarSaldos(nequi: cash.nequi + delta);
        break;
      case 'daviplata':
        cash.actualizarSaldos(daviplata: cash.daviplata + delta);
        break;
    }
  }

  void _showMessage(String message, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green.shade700 : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 980;
        final gap = AppResponsive.gapFor(constraints.maxWidth);
        final listPanel = _buildListPanel();
        final detailPanel = _buildDetailPanel();

        return Container(
          color: _page,
          padding: AppResponsive.pagePaddingFor(constraints.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(compact: compact),
              SizedBox(height: gap),
              _buildSummary(),
              SizedBox(height: gap),
              Expanded(
                child: compact
                    ? DefaultTabController(
                        length: 2,
                        child: Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFEDE3E3)),
                              ),
                              child: const TabBar(
                                labelColor: _brand,
                                unselectedLabelColor: Colors.black54,
                                indicatorColor: _brand,
                                tabs: [
                                  Tab(icon: Icon(Icons.list_alt_rounded), text: 'Entradas'),
                                  Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Detalle'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: TabBarView(
                                children: [listPanel, detailPanel],
                              ),
                            ),
                          ],
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 7, child: listPanel),
                          SizedBox(width: gap),
                          Expanded(flex: 5, child: detailPanel),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader({required bool compact}) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _brand.withOpacity(0.10),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.move_to_inbox_rounded, color: _brand),
        ),
        const SizedBox(width: 13),
        SizedBox(
          width: compact ? 300 : 520,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gestión de entradas',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 3),
              Text(
                'Controla por separado la recepción del inventario y el pago al proveedor.',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: _loading ? null : () => _loadEntries(),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Actualizar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _wine,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: widget.onOpenProveedores,
          icon: const Icon(Icons.add_business_rounded),
          label: const Text('Nueva entrada'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _brand,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    final cards = <Widget>[
      _SummaryCard(
        icon: Icons.inventory_2_outlined,
        label: 'Recepciones pendientes',
        value: _asInt(_summary['recepcion_pendiente']).toString(),
        accent: Colors.orange,
        selected: _receiptFilter == 2 && _paymentFilter == 0,
        onTap: () => _applySummaryFilter(receipt: 2, payment: 0),
      ),
      _SummaryCard(
        icon: Icons.schedule_rounded,
        label: 'Pagos pendientes',
        value: _asInt(_summary['pago_pendiente']).toString(),
        accent: Colors.deepPurple,
        selected: _receiptFilter == 0 && _paymentFilter == 2,
        onTap: () => _applySummaryFilter(receipt: 0, payment: 2),
      ),
      _SummaryCard(
        icon: Icons.task_alt_rounded,
        label: 'Recibidas',
        value: _asInt(_summary['recibidas']).toString(),
        accent: Colors.green,
        selected: _receiptFilter == 1 && _paymentFilter == 0,
        onTap: () => _applySummaryFilter(receipt: 1, payment: 0),
      ),
      _SummaryCard(
        icon: Icons.keyboard_return_rounded,
        label: 'Devueltas',
        value: _asInt(_summary['devueltas']).toString(),
        accent: Colors.redAccent,
        selected: _receiptFilter == 3 && _paymentFilter == 0,
        onTap: () => _applySummaryFilter(receipt: 3, payment: 0),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050
            ? 4
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        const spacing = 12.0;
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map((card) => SizedBox(width: width, child: card)).toList(),
        );
      },
    );
  }

  Widget _buildListPanel() {
    return Container(
      decoration: _panelDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 620;
                final searchWidth = narrow
                    ? constraints.maxWidth
                    : constraints.maxWidth - 340;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: searchWidth,
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Buscar por número, proveedor u observación...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: _page,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: DropdownButtonFormField<int>(
                        value: _receiptFilter,
                        isExpanded: true,
                        decoration: _filterDecoration('Recepción'),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Todas')),
                          DropdownMenuItem(value: 1, child: Text('Recibido')),
                          DropdownMenuItem(value: 2, child: Text('Pendiente')),
                          DropdownMenuItem(value: 3, child: Text('Devuelto')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _receiptFilter = value ?? 0;
                            _pageNumber = 1;
                          });
                          _loadEntries(preserveSelection: false);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: DropdownButtonFormField<int>(
                        value: _paymentFilter,
                        isExpanded: true,
                        decoration: _filterDecoration('Pago'),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Todos')),
                          DropdownMenuItem(value: 1, child: Text('Pagado')),
                          DropdownMenuItem(value: 2, child: Text('Pendiente')),
                          DropdownMenuItem(value: 3, child: Text('Reembolsado')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _paymentFilter = value ?? 0;
                            _pageNumber = 1;
                          });
                          _loadEntries(preserveSelection: false);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _brand))
                : _entries.isEmpty
                    ? _emptyState(
                        Icons.inventory_2_outlined,
                        'No hay entradas con estos filtros',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) => _buildEntryTile(_entries[index]),
                      ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.end,
              children: [
                Text(
                  '$_total entradas',
                  style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600),
                ),
                IconButton(
                  tooltip: 'Página anterior',
                  onPressed: _pageNumber > 1
                      ? () {
                          setState(() => _pageNumber--);
                          _loadEntries(preserveSelection: false);
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text('Página $_pageNumber de $_totalPages'),
                IconButton(
                  tooltip: 'Página siguiente',
                  onPressed: _pageNumber < _totalPages
                      ? () {
                          setState(() => _pageNumber++);
                          _loadEntries(preserveSelection: false);
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryTile(Map<String, dynamic> entry) {
    final selected = _asInt(_selected?['id']) == _asInt(entry['id']);
    final receipt = _asInt(entry['estado_entrada']);
    final payment = _asInt(entry['estado_pago']);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectEntry(entry),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? _brand.withOpacity(0.07) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? _brand.withOpacity(0.55) : Colors.grey.shade200,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: _wine.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  '#${entry['id']}',
                  style: const TextStyle(color: _wine, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (entry['proveedor'] ?? 'Proveedor').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatDate(entry['fecha'])}  •  ${entry['total_items'] ?? 0} productos',
                      style: const TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyUtils.formatCop(_asDouble(entry['valor'])),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      _StatusPill(
                        label: _receiptLabel(receipt),
                        color: _receiptColor(receipt),
                      ),
                      _StatusPill(
                        label: _paymentLabel(payment),
                        color: _paymentColor(payment),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailPanel() {
    return Container(
      decoration: _panelDecoration(),
      child: _selected == null
          ? _emptyState(Icons.touch_app_rounded, 'Selecciona una entrada para ver su detalle')
          : _loadingDetail
              ? const Center(child: CircularProgressIndicator(color: _brand))
              : Column(
                  children: [
                    _buildDetailHeader(),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          _buildStateSection(),
                          const SizedBox(height: 18),
                          _buildItemsSection(),
                          if (_history.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            _buildHistorySection(),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    _buildActions(),
                  ],
                ),
    );
  }

  Widget _buildDetailHeader() {
    final entry = _selected!;
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _brand.withOpacity(0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.receipt_long_rounded, color: _brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Entrada #${entry['id']}',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  (entry['proveedor'] ?? 'Proveedor').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          Text(
            CurrencyUtils.formatCop(_asDouble(entry['valor'])),
            style: const TextStyle(color: _brand, fontSize: 20, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _buildStateSection() {
    final entry = _selected!;
    final receipt = _asInt(entry['estado_entrada']);
    final payment = _asInt(entry['estado_pago']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Estado de la entrada', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 470;
            final cardWidth = stacked ? constraints.maxWidth : (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _StateInfoCard(
                icon: Icons.inventory_2_outlined,
                title: 'Recepción',
                value: _receiptLabel(receipt),
                color: _receiptColor(receipt),
                date: receipt == 1
                    ? _formatDate(entry['fecha_recepcion'])
                    : receipt == 3
                        ? _formatDate(entry['fecha_devolucion'])
                        : 'Sin movimiento',
              ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _StateInfoCard(
                icon: Icons.payments_outlined,
                title: 'Pago',
                value: _paymentLabel(payment),
                color: _paymentColor(payment),
                date: payment == 1
                    ? _formatDate(entry['fecha_pago'])
                    : payment == 3
                        ? _formatDate(entry['fecha_reembolso'])
                        : 'Sin movimiento',
              ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        _InfoLine(label: 'Creada por', value: (entry['empleado'] ?? 'Sin información').toString()),
        _InfoLine(label: 'Fecha', value: _formatDate(entry['fecha'])),
        if ((entry['metodo_pago'] ?? '').toString().trim().isNotEmpty)
          _InfoLine(
            label: 'Método registrado',
            value: _capitalize((entry['metodo_pago'] ?? '').toString()),
          ),
        if ((entry['observaciones'] ?? '').toString().trim().isNotEmpty)
          _InfoLine(label: 'Observaciones', value: entry['observaciones'].toString()),
      ],
    );
  }

  Widget _buildItemsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Productos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            Text('${_items.length} registros', style: const TextStyle(color: Colors.black54)),
          ],
        ),
        const SizedBox(height: 10),
        ..._items.map(
          (item) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _page,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['nombre'] ?? 'Producto').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Stock actual: ${_formatQuantity(_asDouble(item['stock_actual']))}',
                        style: const TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${_formatQuantity(_asDouble(item['cantidad']))} × ${CurrencyUtils.formatCop(_asDouble(item['precio_unitario']))}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Historial de estados', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ..._history.take(8).map(
          (row) {
            final isReceipt = row['tipo_estado'].toString() == 'recepcion';
            final state = _asInt(row['estado_nuevo']);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 5),
                    decoration: BoxDecoration(
                      color: isReceipt ? _receiptColor(state) : _paymentColor(state),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isReceipt ? 'Recepción' : 'Pago'}: ${isReceipt ? _receiptLabel(state) : _paymentLabel(state)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${row['empleado'] ?? 'Usuario'} • ${_formatDate(row['fecha'])}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                        ),
                        if ((row['observacion'] ?? '').toString().trim().isNotEmpty)
                          Text(
                            row['observacion'].toString(),
                            style: const TextStyle(color: Colors.black54, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActions() {
    final receipt = _asInt(_selected?['estado_entrada']);
    final payment = _asInt(_selected?['estado_pago']);
    final buttons = <Widget>[];

    if (receipt == 2) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: _updating ? null : () => _changeReceiptState(1),
          icon: const Icon(Icons.inventory_rounded),
          label: const Text('Marcar recibido'),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
        ),
      );
    }
    if (receipt == 1 || receipt == 2) {
      buttons.add(
        OutlinedButton.icon(
          onPressed: _updating ? null : () => _changeReceiptState(3),
          icon: const Icon(Icons.keyboard_return_rounded),
          label: const Text('Devolver'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.orange.shade800),
        ),
      );
    }
    if (payment == 2) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: _updating ? null : () => _changePaymentState(refund: false),
          icon: const Icon(Icons.payments_rounded),
          label: const Text('Registrar pago'),
          style: ElevatedButton.styleFrom(backgroundColor: _brand, foregroundColor: Colors.white),
        ),
      );
    }
    if (payment == 1) {
      buttons.add(
        OutlinedButton.icon(
          onPressed: _updating ? null : () => _changePaymentState(refund: true),
          icon: const Icon(Icons.currency_exchange_rounded),
          label: const Text('Reembolso'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.deepPurple),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.end,
        children: [
          if (_updating) ...[
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
            ),
            const SizedBox(width: 10),
            const Text('Actualizando...'),
          ],
          ...buttons,
        ],
      ),
    );
  }

  InputDecoration _filterDecoration(String label) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      filled: true,
      fillColor: _page,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFEDE3E3)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D000000),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    );
  }

  Widget _emptyState(IconData icon, String text) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.black26),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: Colors.black45)),
        ],
      ),
    );
  }

  static int _asInt(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;
  static double _asDouble(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0;

  static String _formatDate(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text == 'null') return 'Sin fecha';
    return text.replaceFirst('T', ' ').split('.').first;
  }

  static String _formatQuantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toUpperCase()}${value.substring(1).toLowerCase()}';
  }

  static String _receiptLabel(int state) {
    switch (state) {
      case 1:
        return 'Recibido';
      case 2:
        return 'Pendiente';
      case 3:
        return 'Devuelto';
      default:
        return 'Sin estado';
    }
  }

  static Color _receiptColor(int state) {
    switch (state) {
      case 1:
        return Colors.green;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  static String _paymentLabel(int state) {
    switch (state) {
      case 1:
        return 'Pagado';
      case 2:
        return 'Pendiente';
      case 3:
        return 'Reembolsado';
      default:
        return 'Sin estado';
    }
  }

  static Color _paymentColor(int state) {
    switch (state) {
      case 1:
        return Colors.green;
      case 2:
        return Colors.deepPurple;
      case 3:
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }
}

class _EntryPaymentDialog extends StatefulWidget {
  final bool refund;
  final double amount;
  final String initialMethod;

  const _EntryPaymentDialog({
    required this.refund,
    required this.amount,
    required this.initialMethod,
  });

  @override
  State<_EntryPaymentDialog> createState() => _EntryPaymentDialogState();
}

class _EntryPaymentDialogState extends State<_EntryPaymentDialog> {
  String _method = 'efectivo';
  bool _affectsCash = true;
  final TextEditingController _observationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (['efectivo', 'nequi', 'daviplata'].contains(widget.initialMethod.toLowerCase())) {
      _method = widget.initialMethod.toLowerCase();
    }
  }

  @override
  void dispose() {
    _observationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFFE4002B);
    return Dialog(
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFF351116),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      widget.refund ? Icons.currency_exchange_rounded : Icons.payments_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.refund ? 'Registrar reembolso' : 'Registrar pago',
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          CurrencyUtils.formatCop(widget.amount),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _method,
                    decoration: InputDecoration(
                      labelText: widget.refund ? 'Método del reembolso' : 'Método de pago',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'efectivo', child: Text('Efectivo')),
                      DropdownMenuItem(value: 'nequi', child: Text('Nequi')),
                      DropdownMenuItem(value: 'daviplata', child: Text('Daviplata')),
                    ],
                    onChanged: (value) => setState(() => _method = value ?? 'efectivo'),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    value: _affectsCash,
                    activeColor: brand,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      widget.refund ? 'El reembolso ingresa a la caja' : 'El pago sale de la caja',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      _affectsCash
                          ? 'Se actualizará el saldo del método seleccionado.'
                          : 'Solo quedará el registro administrativo, sin modificar el saldo físico.',
                    ),
                    onChanged: (value) => setState(() => _affectsCash = value),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _observationController,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: InputDecoration(
                      labelText: 'Observación (opcional)',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: const Color(0xFFF7F4F3),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cancel = OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Cancelar'),
                      );
                      final confirm = ElevatedButton(
                        onPressed: () => Navigator.pop(context, {
                          'metodo': _method,
                          'esCaja': _affectsCash,
                          'observacion': _observationController.text.trim(),
                        }),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brand,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          widget.refund ? 'Confirmar reembolso' : 'Confirmar pago',
                        ),
                      );

                      if (constraints.maxWidth < 390) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [confirm, const SizedBox(height: 8), cancel],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: cancel),
                          const SizedBox(width: 10),
                          Expanded(child: confirm),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = widget.selected || _hover;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: 'Filtrar por ${widget.label}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(17),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: widget.selected
                    ? widget.accent.withOpacity(0.10)
                    : highlighted
                        ? widget.accent.withOpacity(0.045)
                        : Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: widget.selected
                      ? widget.accent.withOpacity(0.65)
                      : widget.accent.withOpacity(highlighted ? 0.32 : 0.18),
                  width: widget.selected ? 1.5 : 1,
                ),
                boxShadow: highlighted
                    ? [
                        BoxShadow(
                          color: widget.accent.withOpacity(0.09),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.accent.withOpacity(
                        widget.selected ? 0.18 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.icon, color: widget.accent),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          style: TextStyle(
                            color: widget.selected
                                ? widget.accent
                                : Colors.black54,
                            fontSize: 12,
                            fontWeight: widget.selected
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.value,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: widget.selected ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.filter_alt_rounded,
                      size: 18,
                      color: widget.accent,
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

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _StateInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final String date;

  const _StateInfoCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.black54, fontSize: 11)),
                Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
                Text(date, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black45, fontSize: 10.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(label, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
