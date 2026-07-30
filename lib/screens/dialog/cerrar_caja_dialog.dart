import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:flutter/services.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class CerrarCajaDialog extends StatefulWidget {
  final Map<String, dynamic> caja;

  const CerrarCajaDialog({
    super.key,
    required this.caja,
  });

  @override
  State<CerrarCajaDialog> createState() => _CerrarCajaDialogState();
}

class _CerrarCajaDialogState extends State<CerrarCajaDialog> {
  static const Color _red = Color(0xFFDD0330);
  static const Color _wine = Color(0xFF351116);
  static const Color _surface = Color(0xFFF8F4F4);

  final _formKey = GlobalKey<FormState>();
  final _efectivoCtrl = TextEditingController();
  final _nequiCtrl = TextEditingController();
  final _daviplataCtrl = TextEditingController();
  final _observacionesCtrl = TextEditingController();

  @override
  void dispose() {
    _efectivoCtrl.dispose();
    _nequiCtrl.dispose();
    _daviplataCtrl.dispose();
    _observacionesCtrl.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    Navigator.pop<Map<String, dynamic>>(context, {
      'saldo_real_efectivo': CurrencyUtils.parse(_efectivoCtrl.text),
      'saldo_real_nequi': CurrencyUtils.parse(_nequiCtrl.text),
      'saldo_real_daviplata': CurrencyUtils.parse(_daviplataCtrl.text),
      'observaciones_cierre': _observacionesCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: AppResponsive.dialogInset(context),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 680),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Arqueo real del cierre',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _wine,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Ingresa únicamente los valores realmente contados o verificados. '
                          'El sistema realizará la conciliación de manera interna y la diferencia '
                          'quedará registrada en el reporte de cierre.',
                          style: TextStyle(
                            color: Color(0xFF777179),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final stacked = constraints.maxWidth < 520;
                            final fieldWidth = stacked
                                ? constraints.maxWidth
                                : (constraints.maxWidth - 12) / 2;
                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: fieldWidth,
                                  child: _moneyField(
                                    controller: _efectivoCtrl,
                                    label: 'Efectivo contado',
                                    icon: Icons.payments_rounded,
                                  ),
                                ),
                                SizedBox(
                                  width: fieldWidth,
                                  child: _moneyField(
                                    controller: _nequiCtrl,
                                    label: 'Saldo real Nequi',
                                    icon: Icons.phone_android_rounded,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        _moneyField(
                          controller: _daviplataCtrl,
                          label: 'Saldo real Daviplata',
                          icon: Icons.account_balance_wallet_rounded,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _observacionesCtrl,
                          maxLines: 3,
                          maxLength: 1000,
                          decoration: _decoration(
                            label: 'Observaciones del cierre (opcional)',
                            icon: Icons.notes_rounded,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _actions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: const BoxDecoration(color: _wine),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _red.withOpacity(0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.price_check_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cerrar caja',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Arqueo confidencial por medio de pago',
                  style: TextStyle(color: Color(0xFFD8C9CC), fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _moneyField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: const <TextInputFormatter>[
        ColombianCurrencyInputFormatter(),
      ],
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Ingresa el saldo real';
        }
        if (CurrencyUtils.parse(value) < 0) {
          return 'El valor no puede ser negativo';
        }
        return null;
      },
      decoration: _decoration(label: label, icon: icon),
    );
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _red),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE6DADB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE6DADB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _red, width: 1.5),
      ),
    );
  }

  Widget _actions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0E8E9))),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: _confirmar,
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 19),
            label: const Text(
              'Cerrar y generar reporte',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
