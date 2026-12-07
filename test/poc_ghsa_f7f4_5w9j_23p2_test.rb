# Caller-supplied text passed to to_speech/to_mp3 must never be parsed by a shell (no command injection).
require 'test/unit'
require 'tmpdir'
require File.dirname(__FILE__) + '/../lib/festivaltts4r'

class PocGhsaF7f45w9j23p2Test < Test::Unit::TestCase

  def test_poc_ghsa_f7f4_5w9j_23p2
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'ghsa_f7f4_5w9j_23p2_pwned')
    File.delete(sentinel) if File.exist?(sentinel)

    payload = '"; touch ' + sentinel + '; echo "'

    begin
      payload.to_speech
    rescue FestivalError, StandardError
      # Fixed code may raise (e.g. festival binary missing); that is fine,
      # as long as the injected command never ran.
    end

    assert_false File.exist?(sentinel),
      'shell metacharacters in the spoken text were executed as commands'
  ensure
    File.delete(sentinel) if sentinel && File.exist?(sentinel)
  end
end
