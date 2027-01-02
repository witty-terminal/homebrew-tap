class Witty < Formula
  desc "Fast, native terminal emulator built for humans and AI agents, written in V"
  homepage "https://witty-terminal.github.io/"
  version "0.0.17"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.17/witty-macos-arm64.tar.gz"
      sha256 "ccd7160c4a7cf9ea21b17b9eeb483af9e8743b10ec52eb94000b7c37a41e7aef"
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
      url "https://github.com/witty-terminal/witty/releases/download/0.0.17/witty-linux-aarch64.tar.gz"
      sha256 "c66b304e4caa280638c454e7d1d5b75c10831c624889d5dbe9e69dec0c979897"
    end

    on_intel do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.17/witty-linux-x86_64.tar.gz"
      sha256 "f46a660058fa967f3c03b96e9b76f7859768b415f235ec0ab4dd528df7291789"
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
