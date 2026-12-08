# Arquitectura de TaskFlow

Este documento es una guía rápida para desarrollar en TaskFlow. La aplicación es una API Spring
Boot 3.5.3 con Java 21 y JPA. El paquete raíz es `com.taskflow`.

## Capas y paquetes

El flujo general es:

```text
HTTP -> controller -> service -> repository -> base de datos
                    |
                    +-> model (reglas de negocio)
                    +-> mapper y dto (contrato HTTP)
```

### Entrada HTTP: `controller`

Los controladores reciben solicitudes HTTP, validan sus cuerpos con `@Valid`, delegan los casos de
uso y convierten las entidades a DTOs. No exponen entidades JPA directamente.

- `src/main/java/com/taskflow/controller/TaskController.java`: endpoints de tareas, incluido
  `POST /projects/{projectId}/tasks`.
- `src/main/java/com/taskflow/controller/ProjectController.java`: endpoints de proyectos y
  consulta de sus tareas.
- `src/main/java/com/taskflow/controller/AuthController.java`: registro y login.
- `src/main/java/com/taskflow/controller/InfoController.java`: metadatos públicos del servicio.

### Contrato de la API: `dto`

Los DTO son `record` y definen qué puede entrar y salir de la API:

- `src/main/java/com/taskflow/dto/TaskRequest.java` y
  `src/main/java/com/taskflow/dto/TaskResponse.java`.
- `src/main/java/com/taskflow/dto/ProjectRequest.java` y
  `src/main/java/com/taskflow/dto/ProjectResponse.java`.
- `src/main/java/com/taskflow/dto/TaskStatusUpdateRequest.java`.
- `src/main/java/com/taskflow/dto/ErrorResponse.java`.
- `src/main/java/com/taskflow/dto/auth/LoginRequest.java`,
  `src/main/java/com/taskflow/dto/auth/RegisterRequest.java`,
  `src/main/java/com/taskflow/dto/auth/AuthResponse.java` y
  `src/main/java/com/taskflow/dto/auth/UserResponse.java`.

`TaskRequest` no acepta `id`, `status` ni `projectId`: el id lo asigna la base de datos, toda tarea
nace en `TODO`, y el proyecto se toma de la URL.

### Casos de uso: `service`

Los servicios coordinan repositorios, mappers y entidades:

- `src/main/java/com/taskflow/service/TaskService.java`: creación, edición, borrado, consulta y
  cambios de estado de tareas.
- `src/main/java/com/taskflow/service/ProjectService.java`: proyectos y tareas pertenecientes a un
  proyecto.
- `src/main/java/com/taskflow/service/AuthService.java`: registro, autenticación y emisión de JWT.
- `src/main/java/com/taskflow/service/JpaUserDetailsService.java`: adapta usuarios de la base de
  datos al contrato de Spring Security.
- `src/main/java/com/taskflow/service/ReportService.java`: consultas y reportes.
- `src/main/java/com/taskflow/service/TaskOrders.java`: estrategia de ordenación de tareas.

### Dominio y persistencia: `model` y `repository`

Las entidades JPA también contienen comportamiento de dominio:

- `src/main/java/com/taskflow/model/Task.java`: tarea, invariantes y transiciones de estado.
- `src/main/java/com/taskflow/model/Project.java`: proyecto y su propietario.
- `src/main/java/com/taskflow/model/User.java`: usuario persistido.
- `src/main/java/com/taskflow/model/TaskStatus.java`, `src/main/java/com/taskflow/model/Priority.java`
  y `src/main/java/com/taskflow/model/Role.java`: enumeraciones del dominio.

Los repositorios son interfaces Spring Data:

- `src/main/java/com/taskflow/repository/TaskRepository.java`.
- `src/main/java/com/taskflow/repository/ProjectRepository.java`.
- `src/main/java/com/taskflow/repository/UserRepository.java`.

`TaskRepository` extiende `JpaRepository<Task, Long>`, por lo que `save`, `findById`, `findAll` y
`deleteById` son proporcionados por Spring Data. Sus métodos derivados, como `findByProjectId`,
generan consultas SQL a partir del nombre.

### Adaptación y errores

- `src/main/java/com/taskflow/mapper/TaskMapper.java` y
  `src/main/java/com/taskflow/mapper/ProjectMapper.java` convierten DTOs y entidades de forma
  explícita.
- `src/main/java/com/taskflow/advice/GlobalExceptionHandler.java` convierte excepciones conocidas
  en respuestas JSON uniformes.
- Las excepciones de dominio viven en
  `src/main/java/com/taskflow/exception/TaskValidationException.java`,
  `src/main/java/com/taskflow/exception/TaskStateException.java`,
  `src/main/java/com/taskflow/exception/TaskNotFoundException.java`,
  `src/main/java/com/taskflow/exception/ProjectNotFoundException.java` y
  `src/main/java/com/taskflow/exception/UsernameAlreadyExistsException.java`.

### Seguridad y configuración

- `src/main/java/com/taskflow/config/SecurityConfig.java`: cadena de filtros, rutas públicas,
  CORS, sesiones sin estado y respuestas 401/403.
- `src/main/java/com/taskflow/config/DataSeeder.java`: datos iniciales del perfil H2.
- `src/main/java/com/taskflow/config/OpenApiConfig.java`: configuración de OpenAPI.
- `src/main/java/com/taskflow/security/JwtAuthenticationFilter.java`: lectura y validación del
  header `Authorization`.
- `src/main/java/com/taskflow/security/JwtService.java`: generación y verificación de tokens.
- `src/main/java/com/taskflow/security/ProjectSecurity.java`: comprobación de propietario para
  autorización a nivel de datos.
- `src/main/java/com/taskflow/TaskflowApiApplication.java`: punto de entrada de Spring Boot.

## Recorrido de `POST /projects/{projectId}/tasks`

1. **El filtro de seguridad procesa la petición.**  
   `SecurityConfig` exige autenticación para la ruta. Antes del controlador,
   `JwtAuthenticationFilter` busca `Authorization: Bearer <token>`. `JwtService` verifica la firma,
   vigencia y usuario del token; `JpaUserDetailsService` carga el usuario desde
   `UserRepository`. Si todo es válido, Spring coloca la autenticación y sus roles en el
   `SecurityContext`. Sin token se responde 401; con un token inválido también.

2. **`TaskController` recibe y valida el contrato.**  
   En `src/main/java/com/taskflow/controller/TaskController.java`, `createTask` recibe
   `projectId` desde la ruta y un `TaskRequest` desde el JSON. `@Valid` aplica las reglas de forma
   de `TaskRequest`: título obligatorio de 3 a 120 caracteres y prioridad obligatoria. Si falla,
   `GlobalExceptionHandler` responde 400 y el servicio no se ejecuta.

3. **Se comprueba que exista el proyecto.**  
   El controlador llama a `ProjectService.buscarPorId(projectId)`, que delega en
   `ProjectRepository.findById`. Si el `Optional` está vacío, lanza
   `ProjectNotFoundException`; `GlobalExceptionHandler` la convierte en 404. Esta comprobación
   separa “proyecto inexistente” de “proyecto existente sin tareas”.

4. **`TaskService` inicia la creación.**  
   El controlador llama a `TaskService.crear(request, projectId)`. El servicio no construye una
   tarea con `new` directamente: delega en `TaskMapper.aEntidadNueva`.

5. **`TaskMapper` aplica el camino de creación del dominio.**  
   `TaskMapper.aEntidadNueva` copia los valores permitidos del `TaskRequest` y llama a
   `Task.crear(...)`. La factory establece `id = null` y `status = TODO`, y conserva el
   `projectId` de la URL, no uno enviado por el cliente.

6. **`Task` aplica las reglas de negocio.**  
   En `src/main/java/com/taskflow/model/Task.java` viven las invariantes de la entidad: el título
   debe ser válido, una tarea siempre necesita proyecto y, al crearla, `dueDate` no puede estar en
   el pasado. Si se infringe una regla, `Task.crear` lanza `TaskValidationException`; el advice
   responde 400. La regla de transición “no pasar a `DONE` sin responsable” también vive en
   `Task.setStatus`, aunque no interviene en este POST.

7. **Se guarda en la base de datos.**  
   `TaskService` llama a `TaskRepository.save(nueva)`. Spring Data JPA usa el mapeo de
   `Task`: la tabla es `tasks`, `projectId` se guarda en `project_id`, los enums se almacenan como
   texto y el `id` se genera con `IDENTITY`. La implementación concreta es un proxy creado por
   Spring Data; no hay una clase repository manual.

8. **Se construye la respuesta.**  
   La entidad guardada vuelve con su id asignado. `TaskController` crea una respuesta `201 Created`,
   añade `Location: /tasks/{id}` y usa `TaskMapper.aResponse` para devolver un `TaskResponse`.
   La entidad JPA nunca cruza la frontera HTTP.

## Dónde viven las reglas de negocio

La regla principal es que los datos y las operaciones que los hacen válidos viven juntos en el
modelo:

- `Task.crear(...)` define el estado inicial `TODO`, el id todavía nulo y la restricción de fecha
  al crear.
- El constructor de `Task` usado para rehidratación valida invariantes permanentes, pero permite
  fechas ya vencidas porque una tarea vencida sigue siendo un dato válido que debe poder leerse.
- `Task.setStatus(...)` protege la transición a `DONE`.
- `Task.estaVencida()` calcula si una tarea está vencida.
- `TaskService` orquesta y traduce errores entre capas; no duplica las reglas del dominio.
- `TaskRequest` contiene solo validación de forma en la frontera HTTP. Las reglas que dependen del
  contexto o de una transición permanecen en `Task`.
- `GlobalExceptionHandler` decide cómo representar errores conocidos: 400 para validación, 404
  para recursos inexistentes y 422 para un estado de negocio no permitido.

## Seguridad con JWT

El login es público (`/auth/login`) y se implementa en `AuthController` y `AuthService`.
`AuthenticationManager` usa `JpaUserDetailsService` para consultar `UserRepository` y
`BCryptPasswordEncoder` para comparar la contraseña con el hash almacenado. Si las credenciales
son correctas, `JwtService.generateToken` emite un JWT firmado con HMAC:

- `sub` identifica al usuario mediante su username.
- `role` informa del rol principal.
- `iat` y `exp` indican emisión y expiración.

El cliente envía el token en cada petición protegida:

```http
Authorization: Bearer <token>
```

`JwtAuthenticationFilter` se ejecuta antes del filtro de usuario y contraseña. Verifica el token,
carga de nuevo las authorities desde la base de datos y crea la autenticación de Spring Security.
La aplicación es stateless: no guarda sesión; cada petición lleva su propia prueba de identidad.

`SecurityConfig` deja públicos `/auth/**`, `/info`, Swagger, la consola H2 y los archivos estáticos
de la UI. El resto exige autenticación. Un usuario sin identidad recibe 401. Un usuario autenticado
sin permiso recibe 403. Por ejemplo, `ProjectController` usa
`@PreAuthorize("hasRole('ADMIN') or @projectSecurity.esOwner(...)")` para que solo el propietario o
un administrador pueda borrar un proyecto; `ProjectSecurity` realiza esa comprobación con los datos
persistidos.

## Organización de los tests

Los tests están separados por el alcance de infraestructura que necesitan:

### Unitarios: `src/test/java/com/taskflow/unit/`

Prueban una clase aislada, sin arrancar Spring:

- `src/test/java/com/taskflow/unit/TaskServiceTest.java` usa JUnit 5 y Mockito. Mockea
  `TaskRepository` y comprueba la orquestación, las excepciones y que no se persista una transición
  inválida.
- `src/test/java/com/taskflow/unit/TaskValidationTest.java` prueba directamente las reglas de
  `Task`.
- `src/test/java/com/taskflow/unit/ReportServiceTest.java` prueba `ReportService`.

### Slices: `src/test/java/com/taskflow/slice/`

Arrancan solo una parte de Spring:

- `src/test/java/com/taskflow/slice/TaskControllerTest.java` usa `@WebMvcTest` para probar
  `TaskController`, Jackson, Bean Validation y `GlobalExceptionHandler`. Los servicios son mocks y
  los filtros se desactivan; la seguridad real se prueba en integración.
- `src/test/java/com/taskflow/slice/ProjectControllerTest.java` prueba la capa web de proyectos.
- `src/test/java/com/taskflow/slice/TaskRepositoryTest.java` usa `@DataJpaTest` con H2 en memoria
  para probar el mapeo JPA y las queries derivadas de `TaskRepository`.

### Integración: `src/test/java/com/taskflow/integration/`

Arrancan el contexto completo con `@SpringBootTest` y perfil `test`:

- `src/test/java/com/taskflow/integration/SecurityRulesTest.java` prueba JWT real, rutas públicas,
  401, 403 y autorización por propietario o rol.
- `src/test/java/com/taskflow/integration/AuthControllerTest.java` prueba registro y login.
- `src/test/java/com/taskflow/integration/InfoControllerTest.java` prueba `/info`.
- `src/test/java/com/taskflow/integration/TaskflowApiApplicationTests.java` verifica el arranque.
- `src/test/java/com/taskflow/integration/FlujoCompletoE2ETest.java` prueba un flujo completo de
  extremo a extremo.

`src/test/java/com/taskflow/integration/TaskRepositoryPostgresIT.java` es una prueba de integración
contra PostgreSQL mediante Testcontainers. Las pruebas `*IT.java` no forman parte de `mvn test`
normal; requieren activar explícitamente las pruebas Docker.
