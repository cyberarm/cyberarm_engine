require "opengl"
require "glu"

GL.load_lib
GLU.load_lib

require_relative "renderer/opengl_helper"

require_relative "renderer/camera"
require_relative "renderer/texture"
require_relative "renderer/material"
require_relative "renderer/shader"
require_relative "renderer/model"
require_relative "renderer/mesh"
require_relative "renderer/light"
require_relative "renderer/bone"
require_relative "renderer/skeleton"
require_relative "renderer/render_target"
require_relative "renderer/g_buffer"

require_relative "renderer/texture_manager"
require_relative "renderer/material_manager"
require_relative "renderer/shader_manager"
require_relative "renderer/model_manager"
require_relative "renderer/light_manager"

require_relative "renderer/scene"
require_relative "renderer/render_object"
require_relative "renderer/sound_object"

module CyberarmEngine
  # OpenGL 3.3 deferred renderer with forward rendered transparent objects
  # "Owns" all persistent state, i.e. textures, shaders, mesh data, and materials.
  class Renderer
    include OpenGLHelper
    extend OpenGLHelper

    OPENGL_CONFIGURATION = {}

    # global opengl buffer/memory managers
    @texture_manager = TextureManager.new
    @material_manager = MaterialManager.new
    @shader_manager = ShaderManager.new
    @model_manager = ModelManager.new
    @light_manager = LightManager.new

    @screen_vbo = -1

    def self.texture_manager
      @texture_manager
    end

    def self.material_manager
      @material_manager
    end

    def self.shader_manager
      @shader_manager
    end

    def self.model_manager
      @model_manager
    end

    def self.light_manager
      @light_manager
    end

    def self.screen_vao_bind(&block)
      GL.BindVertexArray(@screen_vao_id)

      block&.call

      screen_vao_unbind if block_given?
    end

    def self.screen_vao_unbind
      GL.BindVertexArray(0)
    end

    def self.screen_vao_setup
      return @screen_vao_id if @screen_vao_id

      # X, Y, Z, U, V
      vertices = [
        -1.0, -1.0, 0.0, 0.0, 0.0,
         1.0, -1.0, 0.0, 1.0, 0.0,
        -1.0,  1.0, 0.0, 0.0, 1.0,

        -1.0,  1.0, 0.0,0.0, 1.0,
         1.0, -1.0, 0.0,1.0, 0.0,
         1.0,  1.0, 0.0, 1.0, 1.0
      ]

      vao_id = create_vertex_array
      gl_error!

      buffer_id = create_buffer
      gl_error!

      data_size = vertices.size * Fiddle::SIZEOF_FLOAT
      blob = pack_buffer_data_floats(vertices)

      GL.BindVertexArray(vao_id)
      gl_error!

      GL.BindBuffer(GL::ARRAY_BUFFER, buffer_id)
      gl_error!
      GL.BufferData(GL::ARRAY_BUFFER, data_size, blob, GL::STATIC_DRAW)
      gl_error!
      GL.EnableVertexAttribArray(0)
      gl_error!
      GL.VertexAttribPointer(0, 3, GL::FLOAT, GL::FALSE, 5 * Fiddle::SIZEOF_FLOAT, 0)
      gl_error!
      GL.EnableVertexAttribArray(1)
      gl_error!
      GL.VertexAttribPointer(1, 2, GL::FLOAT, GL::FALSE, 5 * Fiddle::SIZEOF_FLOAT, 3 * Fiddle::SIZEOF_FLOAT)
      gl_error!

      GL.BindVertexArray(0)
      gl_error!
      @screen_vao_id = vao_id
      pp @screen_vao_id

    end

    # Get estimated gpu memory usage from all managers, in bytes
    def self.memory_usage
      [
        @texture_manager.memory_usage,
        @material_manager.memory_usage,
        @shader_manager.memory_usage,
        @light_manager.memory_usage
      ].sum
    end

    attr_reader :width, :height

    def initialize(width:, height:)
      @width = width
      @height = height

      @deferred_render_target = RenderTarget.new(width: width, height: height, color_buffer: false, depth_buffer: true)
      @forward_render_target = RenderTarget.new(width: width, height: height, color_buffer: true, depth_buffer: true)
      @render_target = @deferred_render_target
      @g_buffer = GBuffer.new(render_target: @render_target)

      @debug_texture = Texture.from_gosu_image(name: "default", image: Gosu::Image.new("#{CYBERARM_ENGINE_ROOT_PATH}/assets/textures/default.png"))
    end

    def read_opengl_configuration
      # reading these values requires a current opengl context, i.e. `Gosu.gl { read_opengl_configuration }`

      int = "    "
      [
        GL::MAX_COLOR_ATTACHMENTS,
        GL::MAX_COMBINED_TEXTURE_IMAGE_UNITS,
        GL::MAX_CLIP_DISTANCES,
        GL::MAX_COMBINED_FRAGMENT_UNIFORM_COMPONENTS,
        GL::MAX_FRAGMENT_UNIFORM_COMPONENTS,
        GL::MAX_FRAGMENT_UNIFORM_BLOCKS,
        GL::MAX_COMBINED_VERTEX_UNIFORM_COMPONENTS,
        GL::MAX_VERTEX_UNIFORM_COMPONENTS,
        GL::MAX_VERTEX_UNIFORM_BLOCKS,
        GL::MAX_VARYING_COMPONENTS,
        GL::MAX_COMBINED_UNIFORM_BLOCKS,
        GL::MAX_UNIFORM_BLOCK_SIZE,
        GL::MAX_VARYING_FLOATS,
        GL::MAX_VERTEX_ATTRIBS,
        GL::MAX_VERTEX_TEXTURE_IMAGE_UNITS,
        GL::MAX_VERTEX_OUTPUT_COMPONENTS,
        GL::MAX_CUBE_MAP_TEXTURE_SIZE,
        GL::MAX_CUBE_MAP_TEXTURE_SIZE,
        GL::MAX_RECTANGLE_TEXTURE_SIZE,
        GL::MAX_TEXTURE_SIZE,
        GL::MAX_TEXTURE_IMAGE_UNITS,
        GL::MAX_RENDERBUFFER_SIZE,
        GL::MAX_VIEWPORT_DIMS,
        GL::NUM_COMPRESSED_TEXTURE_FORMATS,
        # GL::EXTENSIONS,
        GL::MAJOR_VERSION,
        GL::MINOR_VERSION
      ].each do |var|
        GL.GetIntegerv(var, int)
        gl_error!
        OPENGL_CONFIGURATION[var] = int.unpack1("L")
      end

      OPENGL_CONFIGURATION.freeze
    end

    # ensure that all required data has been loaded (mesh data, textures, lights, etc.)
    def prepare(scene)
      read_opengl_configuration unless OPENGL_CONFIGURATION.frozen?
      gl_error!

      @debug_texture.setup if @debug_texture.pending?
      gl_error!

      @deferred_render_target.setup if @deferred_render_target.pending?
      gl_error!
      @forward_render_target.setup if @forward_render_target.pending?
      gl_error!
      @g_buffer.setup if @g_buffer.pending?
      gl_error!

      Renderer.screen_vao_setup
      gl_error!

      Renderer.model_manager.models.select(&:pending?).each do |model|
        Renderer.model_manager.setup_model(model)
        gl_error!
      end

      Renderer.shader_manager.shaders.select(&:pending?).each do |shader|
        Renderer.shader_manager.setup_shader(shader)
        gl_error!
      end
    end

    # this is the fun result, tearful development bit.
    #
    # clear
    # depth pre-pass
    # deferred renderer
    #   g buffer
    #     use depth pre-pass to eager `discard` texels that are behind other opaque geometry
    # forward renderer (if there are any visible transparent meshes)
    #   use depth pre-pass to eager `discard` texels that are hidden behind opaque geometry
    #   write "stencil" to make excluding forward rendered objects from deferred rendered objects easy
    #   merge deferred and forward render result
    # post processing
    #   shadows*
    #   lighting*
    #   screen space reflections
    #   screen space ambient occulsion
    #   depth of field
    #   bloom
    #   chromatic aberration
    #   color balance
    #   tone mapping
    #   vignette
    #   sharpen
    #   tone mapping
    #   fxaa
    #   grain
    # present
    #
    def render(scene)
      @g_buffer.bind do |framebuffer|
        # Clear out old data
        GL.ClearColor(0.0, 0.0, 0.0, 1.0)
        gl_error!
        GL.Clear(GL::COLOR_BUFFER_BIT | GL::DEPTH_BUFFER_BIT)
        gl_error!

        GL.Viewport(0, 0, framebuffer.width, framebuffer.height)
        gl_error!

        depth_prepass(framebuffer, scene)
        gl_error!

        deferred_render_pass(framebuffer, scene)
        gl_error!
      end

      @forward_render_target.bind do |framebuffer|
        forward_render_pass(framebuffer, scene)
        gl_error!
      end

      # TODO: Blend deferred and forward render passes together

      # post_processing(framebuffer, scene)
    end

    def depth_prepass(framebuffer, scene)
      return
      GL.Enable(GL::DEPTH_TEST)
      gl_error!
      GL.Disable(GL::BLEND)
      gl_error!

      scene.render_objects.each do |renderable|
        Renderer.model_manager.bind_model(renderable.model) do |model|
          GL::DrawArrays(GL::TRIANGLES, 0, model.meshes.sum { |m| m.vertices.size })
          gl_error!
        end
      end

      GL.Enable(GL::BLEND)
      gl_error!
      GL.Disable(GL::DEPTH_TEST)
      gl_error!
    end

    def deferred_render_pass(framebuffer, scene)
      GL.Disable(GL::DEPTH_TEST)
      # GL.Enable(GL::DEPTH_TEST)
      gl_error!
      GL.Enable(GL::BLEND)
      gl_error!

      Renderer.shader_manager.shader("g_buffer").bind do |shader|
        scene.render_objects.each do |renderable|
          Renderer.model_manager.bind_model(renderable.model) do |model|
            shader.uniform_transform(
              "uniform_mvp",
              CyberarmEngine::Transform.identity *
              CyberarmEngine::Transform.identity *
              CyberarmEngine::Renderer::Camera.new.perspective(90.0, @width.to_f / @height, 0.001, 10_000.0)
            )
            GL::DrawArrays(GL::TRIANGLES, 0, model.meshes.sum { |m| m.vertices.size })
            gl_error!
          end
        end
      end

      GL.Disable(GL::BLEND)
      gl_error!
      GL.Enable(GL::DEPTH_TEST)
      gl_error!
    end

    def forward_render_pass(framebuffer, scene)
    end

    def post_processing(framebuffer, scene)
    end

    def present(x: 0, y: 0)
      GL.Viewport(x, y, @width, @height)
      gl_error!
      GL.Disable(GL::DEPTH_TEST)
      gl_error!
      GL.Enable(GL::BLEND)
      gl_error!

      Renderer.shader_manager.shader("passthrough").bind do |shader|
        Renderer.screen_vao_bind do
          GL.ActiveTexture(GL::TEXTURE0)
          # @g_buffer.base_color_texture.bind do
          @debug_texture.bind do
            GL::DrawArrays(GL::TRIANGLES, 0, 6)
            gl_error!
          end
        end
      end
    end
  end
end
