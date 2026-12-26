module CyberarmEngine
  class Element
    class Progress < Element
      attr_reader :type

      def initialize(options = {}, block = nil)
        super(options, block)

        @animation_speed = options[:animation_speed] || 3_000
        @marquee_width = (options[:marquee_width] || 0.25).clamp(0.0, 1.0)
        @marquee_offset = 0
        @marquee_animation_time = Gosu.milliseconds
        @type = options[:type] || :linear
        @fraction_background = Background.new(background: styled(:fraction_background))
        self.value = options[:fraction] || 0.0
      end

      def render
        @fraction_background.draw
      end

      def layout
        _width = dimensional_size(@style.width, :width)
        _height = dimensional_size(@style.height, :height)
        @width = _width
        @height = _height

        update_background
      end

      def update_background
        super

        bar_width = content_width * @fraction
        clamped_marquee_offset = @marquee_offset

        if @type == :marquee
          bar_width = content_width * @marquee_width

          if clamped_marquee_offset.negative?
            bar_width = bar_width + clamped_marquee_offset.clamp(-bar_width, 0.0)
            clamped_marquee_offset = 0
          elsif clamped_marquee_offset + bar_width > content_width
            error = (clamped_marquee_offset + bar_width) - content_width

            bar_width = (bar_width - error).clamp(0.0, bar_width)
          end
        end

        @fraction_background.x = @x + styled(:margin_left) + styled(:border_thickness_left) + styled(:padding_left) + clamped_marquee_offset
        @fraction_background.y = @y + styled(:margin_top) + styled(:border_thickness_top) + styled(:padding_top)
        @fraction_background.z = @z
        @fraction_background.width = bar_width
        @fraction_background.height = @height

        @fraction_background.background = styled(:fraction_background)
      end

      def update
        super

        return unless @type == :marquee

        marquee_width = content_width * @marquee_width
        range = content_width + (marquee_width * 0.1) # allow slight overshoot so bar doesn't instantly jump back to start

        @marquee_offset = (content_width * (Gosu.milliseconds - @marquee_animation_time) / @animation_speed) - marquee_width
        @marquee_animation_time = Gosu.milliseconds if @marquee_offset > range

        update_background
        root.gui_state.request_repaint
      end

      def dynamic?
        @type == :marquee
      end

      def type=(type)
        @type = type

        case type
        when :linear
          @marquee_offset = 0
        when :marquee
          @marquee_offset = 0
          @marquee_animation_time = Gosu.milliseconds
        else
          raise ArgumentError, "Only types :linear and :marquee are supported"
        end

        update_background
      end

      def value
        @fraction
      end

      def value=(decimal)
        raise "value must be number" unless decimal.is_a?(Numeric)

        old_value = @fraction

        @fraction = decimal.clamp(0.0, 1.0)
        update_background

        if @fraction != old_value
          root.gui_state.request_repaint
          publish(:changed, @fraction)
        end

        @fraction
      end
    end
  end
end
