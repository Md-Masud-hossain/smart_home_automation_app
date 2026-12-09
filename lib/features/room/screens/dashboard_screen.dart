import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/switch_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room 1 Switches'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      body: BlocBuilder<SwitchCubit, Map<String, bool>>(
        builder: (context, switches) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: switches.entries.map((entry) {
              return Card(
                child: SwitchListTile(
                  title: Text(entry.key.toUpperCase()),
                  value: entry.value,
                  onChanged: (_) {
                    context.read<SwitchCubit>().toggleSwitch(
                      entry.key,
                      entry.value,
                    );
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
