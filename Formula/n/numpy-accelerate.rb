class NumpyAccelerate < Formula
  desc "NumPy with Apple Accelerate for Python"
  homepage "https://numpy.org/"
  version "2.5.5"
  license "BSD-3-Clause"

  bottle do
    root_url "https://github.com/dimpase/homebrew-tap/releases/download/numpy-accelerate-2.5.5"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "fbff49005d91882494f62501b2a83a82a975657d3ab62ea477c2ca0c424b42e9"
  end

  if Homebrew::SimulateSystem.current_arch == :arm
    url "https://files.pythonhosted.org/packages/4c/e1/016c3d9c9c6e5a457d615cfbcf6bcd01a4cabde82c639776be23365186c1/numpy-2.5.5-cp314-cp314-macosx_14_0_arm64.whl", using: :nounzip
    sha256 "229743571f901a082f031f511dc4f926b4b4a714075d98b1ff2af62d836365ac"
  else
    url "https://files.pythonhosted.org/packages/12/7f/f2369b42edb1a32a7f048c2126e6ab5b8bc527308ce9eb6e680ad9c3d2e7/numpy-2.5.5-cp314-cp314-macosx_14_0_x86_64.whl", using: :nounzip
    sha256 "1c24be6a82f5f257afc4dbefde4c3b56dee02146dfed2be2811940e79576b237"
  end

  depends_on "python@3.13" => [:build, :test]
  depends_on "python@3.14" => [:build, :test]
  depends_on :macos
  on_macos do
    depends_on macos: :sonoma

    # The main download is for Python 3.14; this resource supplies Python 3.13.
    resource "NumPy" do
      version "2.5.5"
      on_arm do
        url "https://files.pythonhosted.org/packages/03/bd/a1a721ab8da5632c811caf56b7735646a440eddbbf6e57817ae1a900c9c9/numpy-2.5.5-cp313-cp313-macosx_14_0_arm64.whl", using: :nounzip
        sha256 "e0cf407a83118faf0463ade48a4533982f1737c7c58aac29e08855f7d9ad2977"
      end
      on_intel do
        url "https://files.pythonhosted.org/packages/9c/63/eb5311935b313926d9127ec59632cc74bdf1fa815089fba4dbee9c6dd90c/numpy-2.5.5-cp313-cp313-macosx_14_0_x86_64.whl", using: :nounzip
        sha256 "ac910558645a4b006f70596b450712b8564730c1b2ac10291fcedd656d321ec0"
      end
    end
  end

  conflicts_with "numpy", because: "both install the same Python modules and executables"

  def pythons
    deps.map(&:to_formula)
        .select { |f| f.name.start_with?("python@") }
        .sort_by(&:version)
  end

  def install_wheel(python3)
    system python3, "-m", "pip", "install", "--no-deps", "--ignore-installed", "--no-compile",
           "--prefix=#{prefix}", Dir["*.whl"].fetch(0)
  end

  def install
    pythons.each do |python|
      python3 = python.opt_libexec/"bin/python"
      python_version = Language::Python.major_minor_version(python3)
      if python_version == "3.13"
        resource("NumPy").stage { install_wheel(python3) }
      else
        install_wheel(python3)
      end
    end
  end

  def caveats
    <<~EOS
      To run `f2py`, you may need to `brew install python@3.14`
    EOS
  end

  test do
    pythons.each do |python|
      system python.opt_libexec/"bin/python", "-c", <<~PYTHON
        import pathlib
        import subprocess
        import sys
        import numpy as np
        a = np.array([[3., 1.], [1., 2.]])
        b = np.array([9., 8.])
        assert np.allclose(a @ np.linalg.solve(a, b), b)
        root = pathlib.Path(np.__file__).parent
        installed = pathlib.Path("#{lib}") / f"python{sys.version_info.major}.{sys.version_info.minor}" / "site-packages/numpy/__init__.py"
        assert installed.samefile(np.__file__), root
        if sys.platform == "darwin":
            libraries = list(root.rglob("*.so")) + list(root.rglob("*.dylib"))
            linkage = "\\n".join(subprocess.check_output(["otool", "-L", str(p)], text=True)
                                for p in libraries)
            assert "Accelerate.framework" in linkage
            assert "openblas" not in linkage.lower()
            assert "libgomp" not in linkage.lower()
      PYTHON
    end
  end
end
