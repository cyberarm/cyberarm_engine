module CyberarmEngine
  class Renderer
    class Light
      DIRECTIONAL = 0
      SPOT = 1
      POINT = 2

      def initialize
        @transform = CyberarmEngine::Vector.identity
      end
    end
  end
end
