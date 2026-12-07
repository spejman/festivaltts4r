# Shell metacharacters in to_speech/to_mp3 text or filename must never be executed as commands.
require File.expand_path('test_helper.rb', File.dirname(__FILE__))
require 'tmpdir'

class PocGhsaF7f45w9j23p22Test < Test::Unit::TestCase
  def test_poc_ghsa_f7f4_5w9j_23p2_2
    Dir.mktmpdir do |dir|
      m1 = File.join(dir, "m1"); m2 = File.join(dir, "m2")
      begin; "\";touch #{m1};echo \"".to_speech; rescue StandardError; end
      begin; "hi".to_mp3(File.join(dir, "o.mp3") + "; touch #{m2}"); rescue StandardError; end
      assert(!File.exist?(m1), "text injection executed a shell command")
      assert(!File.exist?(m2), "filename injection executed a shell command")
    end
  end
end
