module CyberarmEngine
  class Renderer
    class Scene

      attr_reader :active_camera, :cameras, :render_objects, :light_objects, :sound_objects

      def initialize
        @cameras = []
        @active_camera = nil

        # models with transform data
        @render_objects = []

        # lights with transform data
        @light_objects = []

        # 3D omni-directional sounds
        @sound_objects = []
      end

      def active_camera=(camera)
        raise "Not a Camera" unless camera.is_a?(CyberarmEngine::Renderer::Camera)

        @active_camera = camera
      end

      def add_render_object(model, transform, bone = nil)
        @render_objects << RenderObject.new(model: model, light: nil, transform: transform, bone: bone)
      end

      def remove_render_object(object)
        @render_objects.delete(object)
      end

      def add_light_object(light, transform, bone = nil)
        object = RenderObject.new(model: nil, light: light, transform: transform, bone: bone)
        @light_objects << object

        object
      end

      def remove_light_object(object)
        @light_objects.delete(object)
      end

      def add_sound_object(sound, transform, bone = nil)
        object = SoundObject.new(model: nil, light: light, transform: transform, bone: bone)
        @sound_objects << object

        object
      end

      def remove_sound_object(object)
        @sound_objects.delete(object)
      end
    end
  end
end
