#
# Ruby Interface to festival tts system
#
# Requires festivaltts and lame.
# Must be run in a UNIX environment.
#
# You can found more information in my english blog http://spejman-on-rails.blogspot.com 
# or in the spanish one http://spejman.blogspot.com 
#
# Work done by Sergio Espeja (http://www.sergioespeja.com) and Mike Mondragon (http://blog.mondragon.cc)
#
# It is free software, and may be redistributed under GPL license.
# Copyright (c) 2007 Sergio Espeja


require 'shellwords'

class String
  
  # Outputs the speech generated with festival tts and the string itself.
  # Can handle these options:
  # - text --> speech given text instead of the string itself.
  # - language --> speech language desired (festival voices for given languages are required )  
  # - festival --> alternative festival program and options besides 'festival --tts'

  def to_speech(params={})  
    text = params[:text] || self
    festival = params[:festival] || "festival --tts"
    language = params[:language]
    unless language.nil?
      unless language.is_a?(String) && language =~ /\A[A-Za-z0-9_.-]+\z/
        raise FestivalError.new("invalid language: #{language.inspect}")
      end
    end

    argv = self.class.argv_for(festival)
    argv += ["--language", language] if language

    self.class.execute([argv], text.to_s)

  end
  
  # Creates a file with name "filename" and with the generated with festival tts, the string itself and lame.
  # Can handle one options:
  # - text --> speech given text instead of the string itself.  
  # - text2wave - alternative text2wave program and options besides 'text2wave'
  # - lame - alternative lame command other than 'lame --alt-preset cbr 16 -a --resample 11 --lowpass 5 --athtype 2 -X3 -'
  def to_mp3(filename, params={})
    text = params[:text] || self
    text2wave = params[:text2wave] || "text2wave"
    # athtype not on all LAMEs, i.e. --athtype 2 
    lame = params[:lame] || "lame --alt-preset cbr 16 -a --resample 11 --lowpass 5 -X3 -"
    raise "to_mp3 language option still not implemented" if params[:language]
    raise FestivalError.new("invalid filename: #{filename.inspect}") unless filename.is_a?(String) && !filename.empty?

    stages = [self.class.argv_for(text2wave), self.class.argv_for(lame)]

    self.class.execute(stages, text.to_s, filename)
  end

  # Turns a command (a String of words, split without a shell, or an Array
  # of argv elements) into an argv list. Never produces a shell command line.
  def self.argv_for(cmd)
    argv = case cmd
           when Array  then cmd
           when String then Shellwords.split(cmd)
           else raise FestivalError.new("invalid command: #{cmd.inspect}")
           end
    if argv.empty? || !argv.all? { |a| a.is_a?(String) }
      raise FestivalError.new("invalid command: #{cmd.inspect}")
    end
    argv
  rescue ArgumentError => err
    raise FestivalError.new(err)
  end

  # Runs +cmd+ without a shell. +cmd+ is a single command (String or argv
  # Array) or an Array of such commands which are connected as a pipeline.
  # +input+ is written to the first command's stdin, the last command's
  # stdout is written to the file +output+ (opened by Ruby) when given.
  # The exit status of the pipeline is that of its last command.
  def self.execute(cmd, input = nil, output = nil)
    stages = (cmd.is_a?(Array) && cmd.all? { |c| c.is_a?(Array) }) ? cmd : [cmd]
    argvs = stages.map { |c| argv_for(c) }
    out_lines = []
    begin
      in_r, in_w = IO.pipe
      log_r, log_w = IO.pipe
      prev_r = in_r
      last_pid = nil
      argvs.each_with_index do |argv, i|
        last = (i == argvs.size - 1)
        next_r = nil
        if last
          out_io = output ? File.open(output, "wb") : log_w
        else
          next_r, out_io = IO.pipe
        end
        begin
          pid = Process.spawn(*argv, :in => prev_r, :out => out_io, :err => log_w)
          last_pid = pid if last
        rescue SystemCallError => err
          # a failed stage; like a shell pipeline only the last status counts
          raise FestivalSystemError.new(err) if last
        end
        prev_r.close
        out_io.close unless out_io.equal?(log_w)
        prev_r = next_r
      end
      log_w.close
      writer = Thread.new do
        begin
          in_w.write(input.to_s) if input
        rescue Errno::EPIPE
        end
        in_w.close
      end
      out_lines = log_r.readlines
      log_r.close
      writer.join
      Process.wait(last_pid)
      e = $?.exitstatus
    rescue FestivalError
      raise
    rescue StandardError => err
      raise FestivalError.new(err)
    else
      raise FestivalSystemError.new("0 not returned:\n#{argvs.inspect}\n#{out_lines}"
        ) unless e.eql?(0)
    end
  end
  
end

##
# A generic application error wrapper for festivaltts4r

class FestivalError < RuntimeError

  ##
  # The original exception

  attr_accessor :original_exception

  ##
  # Creates a new FestivalError with +message+ and +original_exception+

  def initialize(e)
    exception = e.class == String ? StandardError.new(e) : e
    @original_exception = exception
    message = "festivaltts4r error: #{exception.message} (#{exception.class})"
    super message
  end

end

class FestivalSystemError < FestivalError; end
