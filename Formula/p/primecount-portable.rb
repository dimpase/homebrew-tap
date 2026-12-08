class PrimecountPortable < Formula
  desc "Fast prime counting function program and C/C++ library"
  homepage "https://github.com/kimwalisch/primecount"
  url "https://github.com/kimwalisch/primecount/archive/refs/tags/v9.1.tar.gz"
  sha256 "3f0935f74933acaab2ca06e58f8af6cff2e7dc3cc221db0ff5ad6ad9c83f64b1"
  license "BSD-2-Clause"

  keg_only "to use Sage's portable primesieve without replacing Homebrew core"

  depends_on "cmake" => :build
  depends_on "dimpase/tap/primesieve-portable"

  deny_network_access!

  def install
    primesieve_cmake = formula_opt_lib("dimpase/tap/primesieve-portable")/"cmake/primesieve"
    system "cmake", "-S", ".", "-B", "build", "-DBUILD_SHARED_LIBS=ON",
                                              "-DBUILD_LIBPRIMESIEVE=OFF",
                                              "-Dprimesieve_DIR=#{primesieve_cmake}",
                                              "-DCMAKE_INSTALL_RPATH=#{rpath}",
                                              *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_equal "37607912018\n", shell_output("#{bin}/primecount 1e12")
    assert_equal "50847534\n", shell_output("#{bin}/primecount 1e9 --primesieve --threads=1")
    (testpath/"test.cpp").write <<~CPP
      #include <primecount.hpp>
      #include <cstdint>
      int main() {
        primecount::set_num_threads(1);
        if (primecount::pi(int64_t{1000000000000}) != 37607912018)
          return 1;
        return primecount::nth_prime(int64_t{1000000}) == 15485863 ? 0 : 2;
      }
    CPP
    system ENV.cxx, "test.cpp", "-std=c++14", "-I#{include}", "-L#{lib}",
                   "-Wl,-rpath,#{lib}", "-lprimecount", "-o", "test"
    system "./test"
  end
end
