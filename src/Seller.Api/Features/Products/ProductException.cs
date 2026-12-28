namespace Seller.Api.Features.Products;

public sealed class ProductException(int status) : Exception(status switch
{
    400 => "Periksa nama, SKU, status dan versi produk.",
    403 => "Anda tidak memiliki izin produk pada toko ini.",
    404 => "Produk tidak ditemukan pada toko ini.",
    409 => "SKU sudah digunakan atau data berubah. Muat ulang sebelum menyimpan.",
    _ => "Permintaan produk gagal."
})
{
    public int Status { get; } = status;
}
