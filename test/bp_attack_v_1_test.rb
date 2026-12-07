# Variant: params[:text] in to_mp3 is also shell-interpolated (different method + different input slot vs the reproduction test).
require 'test/unit'
require 'tmpdir'
require File.dirname(__FILE__) + '/../lib/festivaltts4r'

class BpAttackV1Test < Test::Unit::TestCase

  def test_params_text_to_mp3_injection
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp',
                         'bp_attack_v_1_pwned')
    File.delete(sentinel) if File.exist?(sentinel)

    payload = '"; touch ' + sentinel + '; echo "'
    outfile = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp',
                        'bp_attack_v_1_out.mp3')

    begin
      "benign".to_mp3(outfile,
                      :text       => payload,
                      :text2wave  => '/bin/true',
                      :lame       => '/bin/true')
    rescue FestivalError, StandardError
      # Fixed code may raise – that is fine.
    end

    assert_false File.exist?(sentinel),
      'shell metacharacters in the :text param of to_mp3 were executed'
  ensure
    File.delete(sentinel) if sentinel && File.exist?(sentinel)
    File.delete(outfile)  if outfile  && File.exist?(outfile)
  end
end
