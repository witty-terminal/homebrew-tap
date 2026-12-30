class Witty < Formula
  desc "Fast, feature-rich, cross-platform terminal emulator written in V"
  homepage "https://witty-terminal.github.io/"
  version "0.0.13"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.13/witty-macos-arm64.tar.gz"
      sha256 "024a55ea7d123cdde5b47e0b9aaf54c3de1d30ad33309588b3af7d05da609220"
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
      url "https://github.com/witty-terminal/witty/releases/download/0.0.13/witty-linux-aarch64.tar.gz"
      sha256 "92fee762b892d978f6b7107cbfc11621d73b8e4c25e4e9808bdb4402fc7f7345"
    end

    on_intel do
      url "https://github.com/witty-terminal/witty/releases/download/0.0.13/witty-linux-x86_64.tar.gz"
      sha256 "c22535a393f2d075140c7b1969a472f3a668d8bdf4955329c636d6c2ecb46207"
    end
  end

  preserve_rpath

  def install
    if OS.mac?
      prefix.install "Witty.app"
      bin.write_exec_script prefix/"Witty.app/Contents/MacOS/witty"
    else
      bin.install "bin/witty"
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
