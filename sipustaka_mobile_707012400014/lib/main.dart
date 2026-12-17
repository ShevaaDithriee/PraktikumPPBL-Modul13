import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/book_cubit.dart';
import 'cubits/book_state.dart';
import 'cubits/loan_cubit.dart';
import 'cubits/loan_state.dart';
import 'pages/home_page.dart';
import 'services/api_service.dart';
import 'utils/helpers.dart';

void main() {
  runApp(MyApp(api: ApiService()));
}

class MyApp extends StatelessWidget {
  final ApiService api;

  const MyApp({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    // 1. Daftarkan Cubit agar bisa dipakai di SEMUA halaman
    return MultiBlocProvider(
      providers: [
        // ..checkLogin() langsung dipanggil saat Cubit dibuat
        BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
        BlocProvider(create: (_) => ThemeCubit()..load()),
        BlocProvider(create: (_) => ConnectivityCubit()),
        BlocProvider(create: (_) => BookCubit(api)..loadBooks()),
        BlocProvider(create: (_) => LoanCubit(api)),
      ],

      // 2. Dengarkan Cubit: tampilkan pesan sebagai SnackBar
      //    dan muat / kosongkan peminjaman saat login / logout
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<AuthCubit, AuthState>(
            // Hanya saat pengguna berganti (login / logout / cek token)
            listenWhen: (previous, current) =>
                previous.user?.id != current.user?.id,
            listener: (context, state) {
              final loanCubit = context.read<LoanCubit>();
              if (state.user != null) {
                loanCubit.loadLoans(userId: state.user!.id);
              } else {
                loanCubit.clear();
              }
            },
          ),
          BlocListener<BookCubit, BookState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<LoanCubit, LoanState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<ConnectivityCubit, bool>(
            listenWhen: (previous, current) => !previous && current,
            listener: (context, online) {
              context.read<BookCubit>().loadBooks();
              final user = context.read<AuthCubit>().state.user;
              if (user != null)
                context.read<LoanCubit>().loadLoans(userId: user.id);
            },
          ),
        ],

        // 3. Aplikasi
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, mode) => MaterialApp(
            title: 'SiPustaka',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: messengerKey,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: const HomePage(),
          ),
        ),
      ),
    );
  }
}
