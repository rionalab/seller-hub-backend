# Coding Standards

- C# file, class, record dan public member: PascalCase; local/parameter: camelCase; private field: _camelCase.
- Interface: I prefix. Metode asynchronous: Async suffix; UseCase: ExecuteAsync.
- Feature dan operation memakai nama bisnis, bukan folder generik Helpers yang menampung semuanya.
- Gunakan nullable reference types, DI constructor, async/await dan CancellationToken pada semua I/O.
- Hindari .Result, .Wait(), async void, service locator dan static mutable state.
- Komentar memakai /* ... */ ketika membantu menjelaskan alasan. Hindari XML summary dan komentar yang mengulang kode.
- Request/response DTO terpisah dari entity. Jangan mengembalikan DataTable atau entity persistence langsung.
- Centralize pesan melalui AppMessages; pertahankan HTTP status yang sesuai.
- Validasi input di batas aplikasi; invariant bisnis tetap ditegakkan dalam domain/UseCase.
- Tangkap exception hanya bila dapat ditangani; middleware menangani exception tak terduga dan mencatat trace ID.
- Redaksi log mengikuti docs/SECURITY.md dan cakupan logging mengikuti docs/LOGGING.md.
- Gunakan konfigurasi bertipe dan validasi konfigurasi penting saat startup.
- Pilihan stack dan persistence mengikuti docs/ARCHITECTURE.md; keamanan query mengikuti docs/SECURITY.md.
- Batas abstraction dan repository mengikuti docs/ARCHITECTURE.md.
- Sertakan path file ketika menjelaskan potongan kode kepada pengguna.
- Pemilihan dan bukti pengujian mengikuti docs/TESTING.md.

## Nama file dan tipe operation

Gunakan nama lengkap yang mencantumkan operation bisnis dan peran tipe, meskipun file sudah berada di folder operation. Nama file mengikuti nama tipe: `{Operation}Request.cs`, `{Operation}Response.cs`, `{Operation}Validator.cs` bila validator dipakai, dan `{Operation}UseCase.cs`.

Contoh ilustratif untuk operation `CreateOrder`:

| File | Nama tipe |
| --- | --- |
| CreateOrderRequest.cs | CreateOrderRequest |
| CreateOrderResponse.cs | CreateOrderResponse |
| CreateOrderValidator.cs | CreateOrderValidator |
| CreateOrderUseCase.cs | CreateOrderUseCase |

Jangan menggunakan nama generik `Request.cs`, `Response.cs`, `Validator.cs`, atau `UseCase.cs` untuk tipe operation. Contoh ini hanya menunjukkan penamaan, bukan menetapkan domain Order atau mewajibkan validator/library tertentu.

## Jumlah tipe per file

Gunakan satu tipe utama per file, dengan nama file mengikuti nama tipe. Tipe nested boleh berada dalam file induknya hanya jika digunakan oleh tipe induk tersebut. Tipe yang digunakan oleh tipe lain ditempatkan dalam file tersendiri; ukuran tipe yang kecil bukan alasan untuk menggabungkan beberapa tipe utama dalam satu file.

## Namespace

Namespace mengikuti root namespace proyek dan susunan folder relatif terhadap direktori proyek. Folder `src` dan nama direktori proyek tidak ditambahkan lagi sebagai segmen namespace.

Contoh: dengan root namespace `Backend.Api`, file `src/Backend.Api/Features/Orders/CreateOrder/CreateOrderRequest.cs` berisi tipe `CreateOrderRequest` dalam namespace `Backend.Api.Features.Orders.CreateOrder`. Request, response, validator dan UseCase dalam folder operation yang sama memakai namespace tersebut. Sesuaikan awalan dengan root namespace proyek ketika starter diadopsi.

## Struktur dan penamaan test

Folder test operation mengikuti `Features/{Feature}/{Operation}/` dalam proyek unit atau integration test sesuai boundary yang diuji. Test domain mengikuti `Features/{Feature}/Domain/`, karena invariant domain dapat dipakai oleh beberapa operation. Buat folder hanya ketika test diperlukan.

Gunakan nama file dan tipe lengkap yang menyebut target pengujian dengan akhiran `Tests`, misalnya `CreateOrderUseCaseTests.cs` berisi `CreateOrderUseCaseTests` dan `CreateOrderEndpointTests.cs` berisi `CreateOrderEndpointTests`.

```text
tests/
├── Backend.UnitTests/
│   └── Features/Orders/
│       ├── CreateOrder/
│       │   └── CreateOrderUseCaseTests.cs
│       └── Domain/
│           └── OrderTests.cs
└── Backend.IntegrationTests/
    └── Features/Orders/CreateOrder/
        └── CreateOrderEndpointTests.cs
```

Namespace mengikuti root namespace proyek test dan folder, misalnya `Backend.UnitTests.Features.Orders.CreateOrder` dan `Backend.IntegrationTests.Features.Orders.CreateOrder`. Nama proyek/feature di atas hanya ilustrasi, bukan kewajiban membuat domain Order.

Nama metode test memakai pola `Method_Kondisi_Hasil`, dengan setiap bagian PascalCase. Contoh test domain sinkron: `Cancel_WhenOrderIsShipped_ThrowsException`. Untuk test asynchronous, pertahankan akhiran `Async`, misalnya `ExecuteAsync_WhenRequestIsValid_CreatesOrderAsync`. Untuk endpoint, bagian pertama dapat memakai HTTP method, misalnya `Post_WhenRequestIsValid_ReturnsCreatedAsync`.

Nama harus menggambarkan perilaku yang benar-benar diperiksa. Konvensi ini tidak memilih framework test, assertion library, atau fixture; ikuti pilihan proyek ketika tersedia.
