module CyberarmEngine
  class Element
    class Container < Element
      include Common

      attr_accessor :stroke_color, :fill_color
      attr_reader :children, :active_children, :gui_state, :scroll_position, :scroll_target_position

      def self.current_container
        @current_container
      end

      def self.current_container=(container)
        raise ArgumentError, "Expected container to an an instance of CyberarmEngine::Element::Container, got #{container.class}" unless container.is_a?(CyberarmEngine::Element::Container)

        @current_container = container
      end

      def initialize(options = {}, block = nil)
        @gui_state = options.delete(:gui_state)
        super

        @last_scroll_position = Vector.new(0, 0)
        @scroll_position = Vector.new(0, 0)
        @scroll_target_position = Vector.new(0, 0)
        @scroll_velocity = Vector.new(0.0, 0.0)
        @scroll_chunk = 120
        @scroll_speed = 40

        if @gui_state
          @width = window.width
          @height = window.height
        end

        @text_color = options[:color]

        @children = []
        @active_children = [] if is_root?

        event(:window_size_changed)
        event(:begin_drag)
        event(:drag_update)
        event(:end_drag)

        subscribe :begin_drag do |_sender, x, y, _button|
          @dragged = true
          @drag_scroll_pos = @scroll_position.clone
          @drag_start_pos = Vector.new(x, y)
          @last_drag_pos = Vector.new(x, y)

          :handled
        end

        subscribe :drag_update do |_sender, x, y, _button|
          if is_a?(Stack)
            target_pos = -@drag_scroll_pos.y + (@drag_start_pos.y - y)
            @scroll_velocity.y = @last_drag_pos.y - y
            # pp @scroll_velocity.y

            @scroll_position.y = -target_pos
            @scroll_target_position.y = -(target_pos + @scroll_velocity.y) # FIXME: improve velocity behavior
          else # Flow
          end

          @last_drag_pos = Vector.new(x, y)

          :handled
        end

        subscribe :end_drag do
          @dragged = nil
          @drag_scroll_pos = nil
          @last_drag_pos = nil
          @drag_start_pos = nil

          :handled
        end
      end

      def draggable?(button)
        button == :left && styled(:scroll) && (height - max_scroll_height).negative?
      end

      def build
        @block&.call(self)

        root.gui_state.request_recalculate_for(self)
      end

      def add(element)
        @children << element

        root.gui_state.request_recalculate_for(self)
      end

      def remove(element)
        root.gui_state.request_recalculate_for(self) if @children.delete(element)
      end

      def append(&block)
        old_container = CyberarmEngine::Element::Container.current_container

        CyberarmEngine::Element::Container.current_container = self
        block&.call(self)

        CyberarmEngine::Element::Container.current_container = old_container

        root.gui_state.request_recalculate_for(self)
      end

      def clear(&block)
        @children.clear

        self.scroll_top = 0

        old_container = CyberarmEngine::Element::Container.current_container

        CyberarmEngine::Element::Container.current_container = self
        block&.call(self)

        CyberarmEngine::Element::Container.current_container = old_container

        root.gui_state.request_recalculate_for(self)
      end

      def render
        Gosu.clip_to(
          @x - 1 + styled(:margin_left) + styled(:border_thickness_left) + styled(:padding_left),
          @y - 1 + styled(:margin_top) + styled(:border_thickness_top) + styled(:padding_top),
          content_width + 1,
          content_height + 1
        ) do

          Gosu.translate(@scroll_position.x, @scroll_position.y) do
            @children.each(&:draw)

            @children.each do |child|
              next unless child.visible?

              child.debug_draw
            end
          end
        end

        debug_draw
      end

      def debug_draw
        super
      end

      def update
        super

        if is_root?
          update_scroll if styled(:scroll)

          @active_children.select(&:visible?).select { |e| e.is_a?(Container) && e.styled(:scroll) }.each(&:update_scroll)
          @active_children.select(&:visible?).each(&:update)

          @gui_state.focused&.update if @gui_state.focused != self
        end
      end

      # return nil if element was not hit, or array of hit elements if hit, includes self.
      def hit_element?(x, y, elements = [])
        return unless hit?(x, y)

        elements << self

        # Offset child hit point by scroll position/offset
        child_x = x - @scroll_position.x
        child_y = y - @scroll_position.y

        @children.reverse_each do |child|
          next unless child.visible?

          case child
          when Container
            if (child.hit_element?(child_x, child_y, elements))
              return elements
            end
          else
            if child.hit?(child_x, child_y)
              elements << child
              return elements
            end
          end
        end

        elements
      end

      def update_child_element_visibity(child)
        child.element_visible = child.x >= ((styled(:margin_left) + @x) - @scroll_position.x) - child.width && child.x <= ((styled(:margin_left) + @x) - @scroll_position.x) + width &&
                                child.y >= ((styled(:margin_top) + @y) - @scroll_position.y) - child.height && child.y <= ((styled(:margin_top) + @y) - @scroll_position.y) + height
      end

      def update_scroll
        unless @dragged
          dt = window.dt.clamp(0.000001, 0.025)
          @scroll_position.x += (((@scroll_target_position.x - @scroll_position.x) * (@scroll_speed / 4.0) * 0.98) * dt).round
          @scroll_position.y += (((@scroll_target_position.y - @scroll_position.y) * (@scroll_speed / 4.0) * 0.98) * dt).round

          # Scrolled PAST top
          if @scroll_position.y > 0
            @scroll_target_position.y = 0

          # Scrolled PAST bottom
          elsif @scroll_position.y < -max_scroll_height
            @scroll_target_position.y = -max_scroll_height
          end
        end

        if @last_scroll_position != @scroll_position
          @children.each { |child| update_child_element_visibity(child) }
          root.gui_state.request_repaint
        end

        @last_scroll_position.x = @scroll_position.x
        @last_scroll_position.y = @scroll_position.y
      end

      def recalculate
        @current_position = Vector.new(styled(:margin_left) + styled(:padding_left), styled(:margin_top) + styled(:padding_top))

        return unless visible?

        Stats.frame&.increment(:gui_recalculations)

        # s = Gosu.milliseconds

        stylize
        layout

        # Old sizes MUST be determined AFTER call to layout
        old_width = width
        old_height = height

        @cached_scroll_width = nil
        @cached_scroll_height = nil

        if is_root?
          @active_children.clear

          @width  = @style.width = window.width
          @height = @style.height = window.height
        else
          @width = 0
          @height = 0

          _width = dimensional_size(@style.width, :width)
          _height = dimensional_size(@style.height, :height)

          @width  = _width  || (@children.map { |c| c.x + c.outer_width }.max.to_f - (styled(:margin_left) + styled(:padding_left))).floor
          @height = _height || (@children.map { |c| c.y + c.outer_height }.max.to_f - (styled(:margin_top) + styled(:padding_top))).floor
        end

        # FIXME: Correctly handle alignment when element has siblings
        # FIXME: Enable alignment for any element, not just containers
        if styled(:v_align)
          space = space_available_height

          case styled(:v_align)
          when :center
            @y = parent.y + parent.outer_height / 2 - outer_height / 2
          when :bottom
            @y = parent.y + parent.outer_height - outer_height
          end
        end

        if styled(:h_align)
          space = space_available_width

          case styled(:h_align)
          when :center
            @x = parent.x + parent.outer_width / 2 - outer_width / 2
          when :right
            @x = parent.x + parent.outer_width - outer_width
          end
        end

        # t = Gosu.milliseconds
        # Move children to parent after positioning
        @children.each do |child|
          root.active_children << child if child.dynamic?

          child.x += (@x + styled(:border_thickness_left))
          child.y += (@y + styled(:border_thickness_top))

          child.stylize
          child.recalculate
          child.reposition # TODO: Implement top,bottom,left,center, and right positioning

          Stats.frame&.increment(:gui_recalculations)

          update_child_element_visibity(child)
        end
        # puts "TOOK: #{Gosu.milliseconds - t}ms to recalculate #{self.class}:0x#{object_id.to_s(16)}'s #{@children.count} children" if is_root?

        update_background

        # Fixes resized container scrolled past bottom
        if old_height != @height
          self.scroll_top = -@scroll_position.y
          @scroll_target_position.y = @scroll_position.y
        end

        # Fixes resized container that is scrolled down from being stuck overscrolled when resized
        if scroll_height < height
          @scroll_target_position.y = 0
        end

        recalculate_if_size_changed

        @active_children.uniq! if is_root?

        # puts "TOOK: #{Gosu.milliseconds - s}ms to recalculate #{self.class}:0x#{self.object_id.to_s(16)}"
      end

      def dynamic?
        styled(:scroll)
      end

      def layout
        raise "Not overridden"
      end

      def max_width
        outer_width
      end

      def fits_on_line?(element) # Flow
        @current_position.x + element.outer_width <= max_width &&
          @current_position.x + element.outer_width <= window.width
      end

      def position_on_current_line(element) # Flow
        element.x = @current_position.x
        element.y = @current_position.y

        @current_position.x += element.outer_width
      end

      def tallest_neighbor(querier, _y_position) # Flow
        response = querier
        @children.each do |child|
          response = child if child.outer_height > response.outer_height
          break if child == querier
        end

        response
      end

      def position_on_next_line(element) # Flow
        @current_position.x = styled(:margin_left) + styled(:padding_left)
        @current_position.y += tallest_neighbor(element, @current_position.y).outer_height

        element.x = @current_position.x
        element.y = @current_position.y

        @current_position.x += element.outer_width
      end

      def move_to_next_line(element) # Stack
        element.x = @current_position.x
        element.y = @current_position.y

        @current_position.y += element.outer_height
      end

      def mouse_wheel_up(sender, x, y)
        return unless styled(:scroll)

        # Allow overscrolling UP, only if one can scroll DOWN
        return unless height < scroll_height

        if @scroll_target_position.y.positive?
          @scroll_target_position.y = @scroll_chunk
        else
          @scroll_target_position.y += @scroll_chunk
        end

        :handled
      end

      def mouse_wheel_down(sender, x, y)
        return unless styled(:scroll)

        return unless height < scroll_height

        if @scroll_target_position.y.positive?
          @scroll_target_position.y = -@scroll_chunk
        else
          @scroll_target_position.y -= @scroll_chunk
        end

        :handled
      end

      def scroll_jump_to_top(sender, x, y)
        return unless styled(:scroll)

        @scroll_position.y = 0
        @scroll_target_position.y = 0

        :handled
      end

      def scroll_jump_to_end(sender, x, y)
        return unless styled(:scroll)

        @scroll_position.y = -max_scroll_height
        @scroll_target_position.y = -max_scroll_height

        :handled
      end

      def scroll_page_up(sender, x, y)
        return unless styled(:scroll)

        @scroll_position.y += height
        @scroll_position.y = 0 if @scroll_position.y > 0
        @scroll_target_position.y = @scroll_position.y

        :handled
      end

      def scroll_page_down(sender, x, y)
        return unless styled(:scroll)

        @scroll_position.y -= height
        @scroll_position.y = -max_scroll_height if @scroll_position.y < -max_scroll_height
        @scroll_target_position.y = @scroll_position.y

        :handled
      end

      def scroll_top
        @scroll_position.y
      end

      def scroll_top=(n)
        n = 0 if n <= 0
        @scroll_position.y = -n

        if max_scroll_height.positive?
          @scroll_position.y = -max_scroll_height if @scroll_position.y.abs > max_scroll_height
        else
          @scroll_position.y = 0
        end

        @scroll_target_position.y = @scroll_position.y
      end

      def value
        @children.map(&:class).join(", ")
      end

      def to_s
        "#{self.class} x=#{x} y=#{y} width=#{width} height=#{height} children=#{@children.size}"
      end

      def write_tree(indent = "", _index = 0)
        puts self

        indent += "  "
        @children.each_with_index do |child, i|
          print "#{indent}#{i}: "

          if child.is_a?(Container)
            child.write_tree(indent)
          else
            puts child
          end
        end
      end
    end
  end
end
