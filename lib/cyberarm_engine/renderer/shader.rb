module CyberarmEngine
  class Renderer
    class Shader
      attr_reader :name

      def initialize(name:, vertex_glsl:, fragment_glsl:, includes_path: nil, optional: false)
        @name = name
        @vertex_glsl = vertex_glsl
        @fragment_glsl = fragment_glsl
        @includes_path = includes_path
        @optional = optional # whether this shader failing to compile is a fatal error or not.

        @enhanced_vertex_glsl = apply_helpers(@vertex_glsl)
        @enhanced_fragment_glsl = apply_helpers(@fragment_glsl)

        # Cache static queries, like uniform location lookups
        @cache = {}

        @program_id = -1
        @compilation_state = nil

        # Register shader with ShaderManager
        CyberarmEngine::Renderer.shader_manager.add_shader(self)
      end

      def pending?
        @program_id.negative?
      end

      # compile and link shader
      def setup
        # compile shader parts
        vertex_shader = nil
        fragment_shader = nil
        [:vertex, :fragment].each do |type|
          status = " " * 4
          shader_type = nil
          shader_source = nil

          case type
          when :vertex
            shader_type = GL::VERTEX_SHADER
            shader_source = @enhanced_vertex_glsl
          when :fragment
            shader_type = GL::FRAGMENT_SHADER
            shader_source = @enhanced_fragment_glsl
          end

          shader_part = GL.CreateShader(shader_type)
          GL.ShaderSource(shader_part, 1, [shader_source].pack("p"), nil)
          GL.CompileShader(shader_part)

          GL.GetShaderiv(shader_part, GL::INFO_LOG_LENGTH, status)
          buffer_length = status.unpack1("L")

          GL.GetShaderiv(shader_part, GL::COMPILE_STATUS, status)
          status = status.unpack1("L")

          # Errors or warnings?
          if status.zero? || buffer_length.positive?
            error_buffer = " " * buffer_length

            # report error
            GL.GetShaderInfoLog(shader_part, error_buffer.size, nil, error_buffer)

            raise "Failed to COMPILE #{type} shader\n\n\n#{error_buffer.strip}\n"
          end

          case type
          when :vertex
            vertex_shader = shader_part
          when :fragment
            fragment_shader = shader_part
          end
        end

        # link shader together
        @program_id = GL.CreateProgram
        GL.AttachShader(@program_id, vertex_shader)
        GL.AttachShader(@program_id, fragment_shader)
        GL.LinkProgram(@program_id)

        status = " " * 4
        GL.GetProgramiv(@program_id, GL::LINK_STATUS, status)

        if status.unpack1("L").zero?
          GL.GetProgramInfoLog(@program_id, error_buffer.size, nil, error_buffer)

          raise "Failed to LINK shader program\n\n\n#{error_buffer.strip}\n"
        end

        # cleanup shader parts
        GL.DeleteShader(vertex_shader)
        GL.DeleteShader(fragment_shader)
      end

      # free shader
      def cleanup
        GL.DeleteProgram(@program_id)
      end

      # WARNING: include recursion possible
      def apply_helpers(glsl)
        planner = []

        lines = glsl.lines

        lines.each_with_index do |line, i|
          case line
          when /\A\#include "([^"]*)"$/i
            filename = $1

            path = format("%s%s%s", @includes_path ? @includes_path : "", @includes_path ? "/" : "", filename)
            if File.exist?(path)
              planner << { line: i, type: :replace, data: apply_helpers(File.read(path)) }
            else
              raise "Requested include file not found: \"#{path}\""
            end
          end
        end

        # last in, first out in order to keep file line numbers useful
        while (plan = planner.pop)
          case plan[:type]
          when :replace
            lines.delete_at(plan[:line])

            lines.insert(plan[:line], plan[:data])
          end
        end

        lines.join
      end

      def bind(&block)
        GL.UseProgram(@program_id)

        block&.call(self)

        unbind if block_given?
      end

      def unbind
        GL.UseProgram(0)
      end

      def get_uniform_location(name)
        location = GL.GetUniformLocation(@program_id, name)

        raise "Invalid uniform name: `#{name}` (is it used in the shader? `#{@name}`, location: #{location})" if location.negative?

        location
      end

      def uniform_transform(name, transform)
        location = get_uniform_location(name)

        GL.UniformMatrix4fv(location, 1, GL::FALSE, transform.to_gl.pack("F16"))
      end

      def uniform_boolean(name, value)
        uniform_integer(name, value == true ? 1 : 0)
      end

      def uniform_integer(name, value)
        location = get_uniform_location(name)

        GL.Uniform1i(location, value)
      end

      def uniform_float(name, value)
        location = get_uniform_location(name)

        GL.Uniform1f(location, value)
      end

      def uniform_vec2(name, vector)
        location = get_uniform_location(name)

        GL.Uniform2f(location, vector.x, vector.y)
      end

      def uniform_vec3(name, vector)
        location = get_uniform_location(name)

        GL.Uniform3f(location, vector.x, vector.y, vector.z)
      end

      def uniform_vec4(name, vector)
        location = get_uniform_location(name)

        GL.Uniform4f(location, vector.x, vector.y, vector.z, vector.w)
      end
    end
  end
end
