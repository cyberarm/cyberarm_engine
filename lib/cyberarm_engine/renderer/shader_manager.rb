module CyberarmEngine
  class Renderer
    class ShaderManager
      def initialize
        @shaders = []
      end

      def memory_usage
        0
      end

      def setup
      end

      def cleanup
      end

      def shaders
        @shaders.clone.freeze
      end

      def shader(name)
        @shaders.find { |s| s.name == name }
      end

      def add_shader(shader)
        @shaders << shader
      end

      def setup_shader(shader)
        shader.setup
      end

      def remove_shader(shader)
        @shaders.delete(shader)
        shader.cleanup
      end
    end
  end
end
