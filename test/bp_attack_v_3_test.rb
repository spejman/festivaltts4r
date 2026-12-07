# Variant: the filename argument of to_mp3 is used as a shell redirect target (different input slot vs the reproduction test).
require 'test/unit'
require 'tmpdir'
require File.dirname(__FILE__) + '/../lib/festivaltts4r'

class BpAttackV3Test < Test::Unit::TestCase

  def test_filename_to_mp3_injection
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp',
                         'bp_attack_v_3_pwned')
    File.delete(sentinel) if File.exist?(sentinel)

    # Filename is placed after '>' with no quoting.
    malicious_filename = '/dev/null; touch ' + sentinel

    begin
      "benign".to_mp3(malicious_filename,
                      :text2wave => '/bin/true',
                      :lame      => '/bin/true')
    rescue FestivalError, StandardError
      # Fixed code may raise – that is fine.
    end

    assert_false File.exist?(sentinel),
      'shell metacharacters in the filename argument of to_mp3 were executed'
  ensure
    File.delete(sentinel) if sentinel && File.exist?(sentinel)
  end
end
