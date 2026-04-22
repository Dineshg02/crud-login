import 'package:admin_dashboard_backend/controllers/auth_controller.dart';
import 'package:admin_dashboard_backend/controllers/application_controller.dart';
import 'package:admin_dashboard_backend/middlewares/auth_middleware.dart';
import 'package:admin_dashboard_backend/services/application_service.dart';
import 'package:admin_dashboard_backend/services/auth_service.dart';
import 'package:admin_dashboard_backend/services/database_service.dart';
import 'package:admin_dashboard_backend/utils/api_response.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

class AppRouter {
  Router get router {
    final router = Router();
    final authController = AuthController(
      AuthService(DatabaseService.instance),
    );
    final applicationController = ApplicationController(
      ApplicationService(DatabaseService.instance),
    );
    final protectedRouter = Router()
      ..post('/applications/create', applicationController.create)
      ..get('/applications/read', applicationController.read)
      ..put('/applications/update/<id>', applicationController.update)
      ..delete('/applications/delete/<id>', applicationController.delete);

    router.get('/health', (Request request) async {
      final db = await DatabaseService.instance.connection;

      return ApiResponse.json({
          'success': true,
          'message': 'Backend is running',
          'databaseConnected': db.connected,
        });
    });

    router.post('/auth/signup', authController.signup);
    router.post('/auth/login', authController.login);
    router.mount('/', const Pipeline().addMiddleware(authMiddleware()).addHandler(protectedRouter.call));

    router.all('/<ignored|.*>', (Request request) {
      return ApiResponse.json(
        {
          'success': false,
          'message': 'Route not found',
        },
        statusCode: 404,
      );
    });

    return router;
  }
}
