# Variant: params[:language] in to_speech is shell-interpolated (different input slot vs the reproduction test).
require 'test/unit'
require 'tmpdir'
require File.dirname(__FILE__) + '/../lib/festivaltts4r'

class BpAttackV2Test < Test::Unit::TestCase

  def test_params_language_to_speech_injection
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp',
                         'bp_attack_v_2_pwned')
    File.delete(sentinel) if File.exist?(sentinel)

    # The language value is appended after "--language " with no escaping.
    payload = 'en; touch ' + sentinel + '; echo '

    begin
      "benign".to_speech(:language => payload,
                         :festival  => '/bin/true')
    rescue FestivalError, StandardError
      # Fixed code may raise – that is fine.
    end

    assert_false File.exist?(sentinel),
      'shell metacharacters in the :language param of to_speech were executed'
  ensure
    File.delete(sentinel) if sentinel && File.exist?(sentinel)
  end
end
