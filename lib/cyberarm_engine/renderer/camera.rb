module CyberarmEngine
  class Renderer
    # TODO: implement gluPerspective
    #       see: https://wikis.khronos.org/opengl/GluPerspective_code
    class Camera
      def initialize(position: CyberarmEngine::Vector.new, orientation: CyberarmEngine::Vector.new(0, 0, 0))
        @position = position
        @orientation = orientation
      end

      def perspective(fov_y_degrees, aspect_ratio, near_plane, far_plane)
        ymax = near_plane * Math.tan(fov_y_degrees * Math::PI / 360.0)
        xmax = ymax * aspect_ratio

        frustum(-xmax, xmax, -ymax, ymax, near_plane, far_plane)
      end

      def frustum(left, right, bottom, top, near_plane, far_plane)
        a = near_plane * 2.0
        b = right - left
        c = top - bottom
        d = far_plane - near_plane

        CyberarmEngine::Transform.new(
          [
            a / b,
            0.0,
            0.0,
            0.0,
            0.0,
            a / c,
            0.0,
            0.0,
            (right + left) / b,
            (top + bottom) / c,
            (-far_plane - near_plane) / d,
            -1.0,
            0.0,
            0.0,
            (-a * far_plane) / d,
            0.0
          ]
        )
      end
    end
  end
end
