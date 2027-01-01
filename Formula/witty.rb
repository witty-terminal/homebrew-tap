class Witty < Formula
  desc "Fast, native terminal emulator built for humans and AI agents, written in V"
  homepage "https://witty-terminal.github.io/"
  version "0.0.16"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.16/witty-macos-arm64.tar.gz"
      sha256 "36d39ac84b2a1eec5c5df86b225549727e0eb475797b92f19e25ad5a68244299"
    end
  end

  on_linux do
    depends_on "patchelf" => :build
    depends_on "freetype"
    depends_on "glib"
    depends_on "libx11"
    depends_on "libxcursor"
    depends_on "libxi"
    depends_on "libxrandr"
    depends_on "mesa"

    on_arm do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.16/witty-linux-aarch64.tar.gz"
      sha256 "7a705d5888076c170e5829fd28e460904d3d28a2dd22c6ef6cf73463020b094f"
    end

    on_intel do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.16/witty-linux-x86_64.tar.gz"
      sha256 "c8bafb57c507138a94693cb287d9d886de4354e182181557f5e7fa9e79b4167a"
    end
  end

  preserve_rpath

  def install
    if OS.mac?
      prefix.install "Witty.app"
      bin.write_exec_script prefix/"Witty.app/Contents/MacOS/witty"
    else
      bin.install "bin/witty"
      bin.install "bin/wittyclient" if File.exist?("bin/wittyclient")
      system formula_opt_bin("patchelf")/"patchelf",
             "--set-rpath", "#{HOMEBREW_PREFIX}/lib:#{lib}",
             bin/"witty"
    end

    lib.install Dir["lib/*"] if Dir.exist?("lib")
    include.install Dir["include/*"] if Dir.exist?("include")

    if Dir.exist?("share")
      rm "share/man/.placeholder" if File.exist?("share/man/.placeholder")
      rmdir "share/man" if Dir.exist?("share/man") && Dir.empty?("share/man")
      share.install Dir["share/*"]
    end

    Dir[share/"applications/*.desktop", share/"pkgconfig/*.pc"].each do |file|
      if File.file?(file) && File.read(file).include?("/home/runner/work/_temp/witty")
        inreplace file, "/home/runner/work/_temp/witty", opt_prefix.to_s
      end
    end
  end

  test do
    (testpath/".cache/witty/sentry").mkpath
    ENV["XDG_CACHE_HOME"] = testpath/".cache"
    ENV["XDG_CONFIG_HOME"] = testpath/".config"
    ENV["XDG_DATA_HOME"] = testpath/".local/share"
    assert_match version.to_s, shell_output("#{bin}/witty --version")
    themes = shell_output("#{bin}/witty +list-themes --plain")
    assert_match "0x96f", themes
    system bin/"witty", "+validate-config", "--config-file=/dev/null"
  end
end
