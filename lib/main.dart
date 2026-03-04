import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: 'https://jvqhtsnyrfvnoesugwck.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp2cWh0c255cmZ2bm9lc3Vnd2NrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzI1MzQ2MTEsImV4cCI6MjA4ODExMDYxMX0.p0LSu_KooNq5fkKWg3SIyIcVw7n8rY4mMQHEcYjCWus',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => checkRole());
  }

  Future<void> checkRole() async {
    try {
      final session = supabase.auth.currentSession;

      if (session == null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
        return;
      }

      final user = supabase.auth.currentUser;

      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', user!.id)
          .maybeSingle();

      if (profile != null && profile['role'] == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminPage()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      }
    } catch (e) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final supabase = Supabase.instance.client;

  int totalBuku = 0;
  int totalUser = 0;
  int totalDipinjam = 0;
  int totalDenda = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchStatistik();
  }

  Future<void> fetchStatistik() async {
    final buku = await supabase.from('books').select();
    final user = await supabase.from('profiles').select();
    final dipinjam = await supabase.from('loans').select().inFilter('status', [
      'dipinjam',
      'terlambat',
    ]);

    final denda = await supabase.from('loans').select().gt('denda', 0);

    int totalDendaTemp = 0;
    for (var loan in denda) {
      totalDendaTemp += (loan['denda'] ?? 0) as int;
    }

    setState(() {
      totalBuku = buku.length;
      totalUser = user.length;
      totalDipinjam = dipinjam.length;
      totalDenda = totalDendaTemp;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        actions: [
          IconButton(
            onPressed: () async {
              await supabase.auth.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  StatistikCard(
                    title: "Total Buku",
                    value: totalBuku.toString(),
                  ),
                  StatistikCard(
                    title: "Total User",
                    value: totalUser.toString(),
                  ),
                  StatistikCard(
                    title: "Sedang Dipinjam",
                    value: totalDipinjam.toString(),
                  ),
                  StatistikCard(title: "Total Denda", value: "Rp$totalDenda"),
                  const SizedBox(height: 20),
                  ListTile(
                    leading: const Icon(Icons.book),
                    title: const Text("Kelola Buku"),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const KelolaBukuPage(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.list),
                    title: const Text("Data User"),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SemuaLoanPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class StatistikCard extends StatelessWidget {
  final String title;
  final String value;

  const StatistikCard({super.key, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(title),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class KelolaBukuPage extends StatefulWidget {
  const KelolaBukuPage({super.key});

  @override
  State<KelolaBukuPage> createState() => _KelolaBukuPageState();
}

class _KelolaBukuPageState extends State<KelolaBukuPage> {
  final supabase = Supabase.instance.client;
  List books = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchBooks();
  }

  Future<void> fetchBooks() async {
    final response = await supabase.from('books').select().order('created_at');

    setState(() {
      books = response;
      isLoading = false;
    });
  }

  Future<void> hapusBuku(String id) async {
    await supabase.from('books').delete().eq('id', id);
    fetchBooks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Kelola Buku")),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TambahBukuPage()),
          ).then((_) => fetchBooks());
        },
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: books.length,
              itemBuilder: (context, index) {
                final book = books[index];

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(book['judul']),
                    subtitle: Text("Stok: ${book['stok']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditBukuPage(book: book),
                              ),
                            ).then((_) => fetchBooks());
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => hapusBuku(book['id']),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class EditBukuPage extends StatefulWidget {
  final Map book;

  const EditBukuPage({super.key, required this.book});

  @override
  State<EditBukuPage> createState() => _EditBukuPageState();
}

class _EditBukuPageState extends State<EditBukuPage> {
  final supabase = Supabase.instance.client;

  late TextEditingController judulController;
  late TextEditingController penulisController;
  late TextEditingController kategoriController;
  late TextEditingController stokController;

  @override
  void initState() {
    super.initState();
    judulController = TextEditingController(text: widget.book['judul']);
    penulisController = TextEditingController(text: widget.book['penulis']);
    kategoriController = TextEditingController(text: widget.book['kategori']);
    stokController = TextEditingController(
      text: widget.book['stok'].toString(),
    );
  }

  Future<void> updateBuku() async {
    await supabase
        .from('books')
        .update({
          'judul': judulController.text,
          'penulis': penulisController.text,
          'kategori': kategoriController.text,
          'stok': int.parse(stokController.text),
        })
        .eq('id', widget.book['id']);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Buku")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: judulController),
            TextField(controller: penulisController),
            TextField(controller: kategoriController),
            TextField(
              controller: stokController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: updateBuku, child: const Text("Update")),
          ],
        ),
      ),
    );
  }
}

class SemuaLoanPage extends StatefulWidget {
  const SemuaLoanPage({super.key});

  @override
  State<SemuaLoanPage> createState() => _SemuaLoanPageState();
}

class _SemuaLoanPageState extends State<SemuaLoanPage> {
  final supabase = Supabase.instance.client;
  List users = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    final response = await supabase.from('profiles').select().order('nama');

    setState(() {
      users = response;
      isLoading = false;
    });
  }

  // ===============================
  // 🔴 HAPUS USER DENGAN KONFIRMASI
  // ===============================
  Future<void> hapusUser(String userId) async {
    final currentUser = supabase.auth.currentUser;

    if (currentUser!.id == userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak bisa menghapus diri sendiri")),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus User"),
        content: const Text("Yakin ingin menghapus user ini?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hapus"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase.from('loans').delete().eq('user_id', userId);
      await supabase.from('profiles').delete().eq('id', userId);

      fetchUsers();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("User berhasil dihapus")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // ===============================
  // 🔁 UBAH ROLE
  // ===============================
  Future<void> ubahRole(Map user) async {
    final currentUser = supabase.auth.currentUser;

    if (currentUser!.id == user['id']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak bisa mengubah role sendiri")),
      );
      return;
    }

    final newRole = user['role'] == 'admin' ? 'user' : 'admin';

    try {
      await supabase
          .from('profiles')
          .update({'role': newRole})
          .eq('id', user['id']);

      fetchUsers();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Role diubah menjadi $newRole")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Daftar User")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(user['nama']),
                    subtitle: Text("Role: ${user['role']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => ubahRole(user),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => hapusUser(user['id']),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_forward_ios),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RiwayatUserPage(
                                  userId: user['id'],
                                  nama: user['nama'],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class RiwayatUserPage extends StatefulWidget {
  final String userId;
  final String nama;

  const RiwayatUserPage({super.key, required this.userId, required this.nama});

  @override
  State<RiwayatUserPage> createState() => _RiwayatUserPageState();
}

class _RiwayatUserPageState extends State<RiwayatUserPage> {
  final supabase = Supabase.instance.client;
  List loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLoans();
  }

  Future<void> fetchLoans() async {
    final response = await supabase
        .from('loans')
        .select('*, books(*)')
        .eq('user_id', widget.userId)
        .order('tanggal_pinjam', ascending: false);

    setState(() {
      loans = response;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Riwayat ${widget.nama}")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loans.isEmpty
          ? const Center(child: Text("Belum ada peminjaman"))
          : ListView.builder(
              itemCount: loans.length,
              itemBuilder: (context, index) {
                final loan = loans[index];
                final book = loan['books'];

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(book['judul']),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Status: ${loan['status']}"),
                        Text("Denda: Rp${loan['denda']}"),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class TambahBukuPage extends StatefulWidget {
  const TambahBukuPage({super.key});

  @override
  State<TambahBukuPage> createState() => _TambahBukuPageState();
}

class _TambahBukuPageState extends State<TambahBukuPage> {
  final supabase = Supabase.instance.client;

  final judulController = TextEditingController();
  final penulisController = TextEditingController();
  final kategoriController = TextEditingController();
  final stokController = TextEditingController();

  Future<void> tambahBuku() async {
    try {
      await supabase.from('books').insert({
        'judul': judulController.text,
        'penulis': penulisController.text,
        'kategori': kategoriController.text,
        'stok': int.parse(stokController.text),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Buku berhasil ditambahkan")),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Tambah Buku")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: judulController,
              decoration: const InputDecoration(labelText: "Judul"),
            ),
            TextField(
              controller: penulisController,
              decoration: const InputDecoration(labelText: "Penulis"),
            ),
            TextField(
              controller: kategoriController,
              decoration: const InputDecoration(labelText: "Kategori"),
            ),
            TextField(
              controller: stokController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Stok"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: tambahBuku, child: const Text("Simpan")),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  final supabase = Supabase.instance.client;
  List loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLoans();
  }

  Future<void> fetchLoans() async {
    final user = supabase.auth.currentUser;

    final response = await supabase
        .from('loans')
        .select('*, books(*)')
        .eq('user_id', user!.id)
        .order('tanggal_pinjam', ascending: false);

    final now = DateTime.now();

    for (var loan in response) {
      if (loan['status'] == 'dipinjam') {
        final jatuhTempo = DateTime.parse(loan['tanggal_jatuh_tempo']);

        if (now.isAfter(jatuhTempo)) {
          await supabase
              .from('loans')
              .update({'status': 'terlambat'})
              .eq('id', loan['id']);

          loan['status'] = 'terlambat';
        }
      }
    }

    setState(() {
      loans = response;
      isLoading = false;
    });
  }

  Future<void> kembalikanBuku(Map loan) async {
    try {
      final now = DateTime.now();
      final jatuhTempo = DateTime.parse(loan['tanggal_jatuh_tempo']);

      int denda = 0;
      String status = "kembali";

      if (now.isAfter(jatuhTempo)) {
        final selisihHari = now.difference(jatuhTempo).inDays;
        denda = selisihHari * 1000; // 1000 per hari
        status = "terlambat";
      }

      // Update loan
      await supabase
          .from('loans')
          .update({
            'tanggal_kembali': now.toIso8601String(),
            'status': status,
            'denda': denda,
          })
          .eq('id', loan['id']);

      // Tambah stok buku
      await supabase
          .from('books')
          .update({'stok': loan['books']['stok'] + 1})
          .eq('id', loan['book_id']);

      await fetchLoans();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Buku dikembalikan. Denda: Rp$denda")),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Riwayat Peminjaman")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loans.isEmpty
          ? const Center(child: Text("Belum ada riwayat"))
          : ListView.builder(
              itemCount: loans.length,
              itemBuilder: (context, index) {
                final loan = loans[index];
                final book = loan['books'];

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(book['judul']),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Status: ${loan['status']}"),
                        Text("Jatuh Tempo: ${loan['tanggal_jatuh_tempo']}"),
                        if (loan['denda'] != null && loan['denda'] > 0)
                          Text("Denda: Rp${loan['denda']}"),
                      ],
                    ),
                    trailing: loan['status'] == 'dipinjam'
                        ? ElevatedButton(
                            onPressed: () => kembalikanBuku(loan),
                            child: const Text("Kembalikan"),
                          )
                        : null,
                  ),
                );
              },
            ),
    );
  }
}

class DendaPage extends StatefulWidget {
  const DendaPage({super.key});

  @override
  State<DendaPage> createState() => _DendaPageState();
}

class _DendaPageState extends State<DendaPage> {
  final supabase = Supabase.instance.client;
  List loans = [];
  bool isLoading = true;
  int totalDenda = 0;

  @override
  void initState() {
    super.initState();
    fetchDenda();
  }

  Future<void> fetchDenda() async {
    final user = supabase.auth.currentUser;

    final response = await supabase
        .from('loans')
        .select('*, books(*)')
        .eq('user_id', user!.id)
        .gt('denda', 0)
        .order('tanggal_pinjam', ascending: false);

    int total = 0;
    for (var loan in response) {
      total += (loan['denda'] ?? 0) as int;
    }

    setState(() {
      loans = response;
      totalDenda = total;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Denda Saya")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loans.isEmpty
          ? const Center(child: Text("Tidak ada denda 🎉"))
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.red.shade100,
                  child: Text(
                    "Total Denda: Rp$totalDenda",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: loans.length,
                    itemBuilder: (context, index) {
                      final loan = loans[index];
                      final book = loan['books'];

                      return Card(
                        margin: const EdgeInsets.all(10),
                        child: ListTile(
                          title: Text(book['judul']),
                          subtitle: Text("Denda: Rp${loan['denda']}"),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _HomePageState extends State<HomePage> {
  final supabase = Supabase.instance.client;
  List books = [];
  Set<String> bukuDipinjamIds = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchBooks();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    fetchBooks();
  }

  Future<void> fetchBooks() async {
    final user = supabase.auth.currentUser;

    final bookResponse = await supabase
        .from('books')
        .select()
        .order('created_at', ascending: false);

    final loanResponse = await supabase
        .from('loans')
        .select()
        .eq('user_id', user!.id)
        .inFilter('status', ['dipinjam', 'terlambat']);

    bukuDipinjamIds = loanResponse
        .map<String>((loan) => loan['book_id'] as String)
        .toSet();

    setState(() {
      books = bookResponse;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Daftar Buku"),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BukuSayaPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiwayatPage()),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.payments),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DendaPage()),
              );
            },
          ),

          IconButton(
            onPressed: () async {
              await supabase.auth.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : books.isEmpty
          ? const Center(child: Text("Belum ada buku"))
          : ListView.builder(
              itemCount: books.length,
              itemBuilder: (context, index) {
                final book = books[index];
                final isDipinjam = bukuDipinjamIds.contains(book['id']);

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(book['judul']),
                    subtitle: Text(
                      "${book['penulis']} • Stok: ${book['stok']}",
                    ),
                    trailing: isDipinjam
                        ? const Text(
                            "Dipinjam",
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : ElevatedButton(
                            onPressed: book['stok'] > 0
                                ? () => pinjamBuku(book)
                                : null,
                            child: const Text("Pinjam"),
                          ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> pinjamBuku(Map book) async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final existingLoan = await supabase
          .from('loans')
          .select()
          .eq('user_id', user.id)
          .eq('book_id', book['id'])
          .eq('status', 'dipinjam');

      if (existingLoan.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Kamu masih meminjam buku ini")),
        );
        return;
      }

      final activeLoans = await supabase
          .from('loans')
          .select()
          .eq('user_id', user.id)
          .inFilter('status', ['dipinjam', 'terlambat']);

      if (activeLoans.length >= 3) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Maksimal 3 buku aktif")));
        return;
      }

      final unpaidDenda = await supabase
          .from('loans')
          .select()
          .eq('user_id', user.id)
          .gt('denda', 0)
          .inFilter('status', ['terlambat']);

      if (unpaidDenda.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Selesaikan denda terlebih dahulu")),
        );
        return;
      }

      if (book['stok'] <= 0) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Stok habis")));
        return;
      }

      final now = DateTime.now();
      final jatuhTempo = now.add(const Duration(days: 7));

      await supabase.from('loans').insert({
        'user_id': user.id,
        'book_id': book['id'],
        'tanggal_pinjam': now.toIso8601String(),
        'tanggal_jatuh_tempo': jatuhTempo.toIso8601String(),
        'status': 'dipinjam',
      });

      await supabase
          .from('books')
          .update({'stok': book['stok'] - 1})
          .eq('id', book['id']);

      setState(() {
        bukuDipinjamIds.add(book['id']);

        final index = books.indexWhere((b) => b['id'] == book['id']);
        if (index != -1) {
          books[index]['stok'] = books[index]['stok'] - 1;
        }
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Berhasil meminjam buku ✅")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Terjadi kesalahan: $e")));
    }
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;

  Future<void> login() async {
    setState(() => isLoading = true);

    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Login gagal: $e")));
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Login Library",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isLoading ? null : login,
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Login"),
            ),

            const SizedBox(height: 10),

            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterPage()),
                );
              },
              child: const Text("Belum punya akun? Register"),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final supabase = Supabase.instance.client;

  String nama = "";
  String email = "";
  int totalPinjam = 0;
  int totalDenda = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    final user = supabase.auth.currentUser;

    final profile = await supabase
        .from('profiles')
        .select()
        .eq('id', user!.id)
        .single();

    final loans = await supabase.from('loans').select().eq('user_id', user.id);

    int totalDendaTemp = 0;
    for (var loan in loans) {
      totalDendaTemp += (loan['denda'] ?? 0) as int;
    }

    setState(() {
      nama = profile['nama'];
      email = user.email ?? "";
      totalPinjam = loans.length;
      totalDenda = totalDendaTemp;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profil Saya")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Nama: $nama"),
                  const SizedBox(height: 10),
                  Text("Email: $email"),
                  const SizedBox(height: 10),
                  Text("Total Peminjaman: $totalPinjam"),
                  const SizedBox(height: 10),
                  Text("Total Denda: Rp$totalDenda"),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: () async {
                      await supabase.auth.signOut();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      );
                    },
                    child: const Text("Logout"),
                  ),
                ],
              ),
            ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final supabase = Supabase.instance.client;

  final namaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;

  Future<void> register() async {
    setState(() => isLoading = true);

    try {
      final response = await supabase.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final user = response.user;

      if (user != null) {
        await supabase.from('profiles').insert({
          'id': user.id,
          'nama': namaController.text.trim(),
          'role': 'user',
        });
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Register berhasil")));

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Register gagal: $e")));
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(labelText: "Nama"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isLoading ? null : register,
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Register"),
            ),
          ],
        ),
      ),
    );
  }
}

class BukuSayaPage extends StatefulWidget {
  const BukuSayaPage({super.key});

  @override
  State<BukuSayaPage> createState() => _BukuSayaPageState();
}

class _BukuSayaPageState extends State<BukuSayaPage> {
  final supabase = Supabase.instance.client;
  List loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchBukuSaya();
  }

  Future<void> fetchBukuSaya() async {
    final user = supabase.auth.currentUser;

    final response = await supabase
        .from('loans')
        .select('*, books(*)')
        .eq('user_id', user!.id)
        .inFilter('status', ['dipinjam', 'terlambat'])
        .order('tanggal_pinjam', ascending: false);

    setState(() {
      loans = response;
      isLoading = false;
    });
  }

  Future<void> kembalikanBuku(Map loan) async {
    final now = DateTime.now();
    final jatuhTempo = DateTime.parse(loan['tanggal_jatuh_tempo']);

    int denda = 0;
    String status = "kembali";

    if (now.isAfter(jatuhTempo)) {
      final selisihHari = now.difference(jatuhTempo).inDays;
      denda = selisihHari * 1000;
      status = "terlambat";
    }

    await supabase
        .from('loans')
        .update({
          'tanggal_kembali': now.toIso8601String(),
          'status': status,
          'denda': denda,
        })
        .eq('id', loan['id']);

    await supabase
        .from('books')
        .update({'stok': loan['books']['stok'] + 1})
        .eq('id', loan['book_id']);

    fetchBukuSaya();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Buku dikembalikan. Denda: Rp$denda")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Buku Saya")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loans.isEmpty
          ? const Center(child: Text("Tidak ada buku dipinjam"))
          : ListView.builder(
              itemCount: loans.length,
              itemBuilder: (context, index) {
                final loan = loans[index];
                final book = loan['books'];

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(book['judul']),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Status: ${loan['status']}"),
                        Text("Jatuh Tempo: ${loan['tanggal_jatuh_tempo']}"),
                        if (loan['denda'] != null && loan['denda'] > 0)
                          Text("Denda: Rp${loan['denda']}"),
                      ],
                    ),
                    trailing: ElevatedButton(
                      onPressed: () => kembalikanBuku(loan),
                      child: const Text("Kembalikan"),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
