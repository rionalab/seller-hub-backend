namespace Seller.Api.Features.Stores;

public sealed class StoreAccessException(int status) : Exception(MessageFor(status))
{
    public int Status { get; } = status;
    private static string MessageFor(int status) => status switch
    {
        400 => "Periksa nama, peran dan daftar izin. Hak khusus Owner tidak dapat diberikan.",
        401 => "Masuk menggunakan akun penerima undangan.",
        403 => "Akun ini tidak memiliki izin untuk tindakan atau toko tersebut.",
        404 => "Data tidak ditemukan pada toko ini.",
        409 => "Data sudah berubah atau sudah tersedia. Muat ulang. Owner tidak dapat diubah atau dicabut.",
        410 => "Undangan tidak berlaku. Minta Owner mengirim ulang.",
        _ => "Permintaan gagal."
    };
}
