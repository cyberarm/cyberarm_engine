module CyberarmEngine
  class Renderer
    class Scene

      attr_reader :active_camera, :cameras, :render_objects

      def initialize
        @cameras = []
        @active_camera = nil

        # meshes with transform data
        @render_objects = []
      end

      def active_camera=(camera)
        raise "Not a Camera" unless camera.is_a?(CyberarmEngine::Renderer::Camera)
      end
    end
  end
end
