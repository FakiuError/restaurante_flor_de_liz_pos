import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/services/gastos_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class NuevoGastoDialog extends StatefulWidget {
  const NuevoGastoDialog({super.key});

  @override
  State<NuevoGastoDialog> createState() => _NuevoGastoDialogState();
}

class _NuevoGastoDialogState extends State<NuevoGastoDialog> {
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _montoCtrl = TextEditingController();

  bool? esCaja;
  String? metodoPago;

  final List<String> _metodosPago = [
    'efectivo',
    'nequi',
    'daviplata',
  ];

  @override
  void dispose() {
    _descCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: AppResponsive.dialogInset(context),
      title: const Text(
        'Nuevo gasto',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: AppResponsive.dialogConstraints(context, maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Descripción del gasto',

                  border: OutlineInputBorder(),

                  floatingLabelStyle: TextStyle(
                    color: Colors.black,
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.black,
                      width: 2.0,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              /// MONTO
              TextField(
                controller: _montoCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [ColombianCurrencyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  hintText: '\$ 0',
                  border: OutlineInputBorder(),

                  floatingLabelStyle: TextStyle(
                    color: Colors.black,
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.black,
                      width: 2.0,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              /// ¿SALE DE CAJA?
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '¿Sale de caja diaria?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              RadioListTile<bool>(
                title: const Text('Sí'),
                value: true,
                groupValue: esCaja,
                activeColor: const Color(0xFFdd0330),
                onChanged: (v) => setState(() => esCaja = v),
              ),

              RadioListTile<bool>(
                title: const Text('No'),
                value: false,
                groupValue: esCaja,
                activeColor: const Color(0xFFdd0330),
                onChanged: (v) => setState(() => esCaja = v),
              ),

              const Divider(height: 28),

              /// MÉTODO DE PAGO
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Método de pago',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _metodosPago.map((m) {
                  final seleccionado = metodoPago == m;

                  return ChoiceChip(
                    label: Text(
                      m.toUpperCase(),
                      style: TextStyle(
                        color: seleccionado
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                    selected: seleccionado,
                    selectedColor: const Color(0xFFdd0330),
                    onSelected: (_) {
                      setState(() => metodoPago = m);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            foregroundColor: Colors.black
          ),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFdd0330),
            foregroundColor: Colors.white,
          ),
          onPressed: _guardar,
          child: const Text('Guardar gasto'),
        ),
      ],
    );
  }

  Future<void> _guardar() async {
    final descripcion = _descCtrl.text.trim();
    final monto = CurrencyUtils.parse(_montoCtrl.text);

    if (descripcion.isEmpty ||
        monto <= 0 ||
        esCaja == null ||
        metodoPago == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete todos los campos obligatorios'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final ok = await GastosService().crearGasto(
      descripcion: descripcion,
      monto: monto,
      esCaja: esCaja!,
      metodo: metodoPago!,
    );

    if (ok && mounted) {
      Navigator.pop(context, true);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al registrar el gasto'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
