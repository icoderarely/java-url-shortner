# URL Shortener Backend (REST API)

A professionally structured, resume-ready RESTful URL Shortener API built using **Java 21**, **Spring Boot 4**, **Spring Security**, **PostgreSQL**, and **JWT Authentication**. This project demonstrates standard backend best practices, including layered architecture, security access boundaries, paginated queries, custom input validation, and global exception mapping.

---

## Technical Stack

* **Language**: Java 21
* **Framework**: Spring Boot 4.0.6 (Spring Web, Spring Security, Spring Data JPA, Spring Validation)
* **Database**: PostgreSQL (relational storage with index optimizations)
* **Authentication**: JSON Web Token (JJWT 0.12.5) with BCrypt password hashing
* **Build System**: Maven

---

## Core Features

1. **User Authentication & Security**:
   - Secure registrations and logins.
   - BCrypt password encoding.
   - Stateless JWT authentication via a custom `OncePerRequestFilter`.
   - Protected routes vs. public routes (redirects, registration, login).
2. **URL Shortening Business Logic**:
   - Automatic generation of unique 8-character alphanumeric short codes.
   - Optional custom short codes (validated to be alphanumeric and 3-10 characters).
   - Strict original URL validation (must be a valid parseable URI starting with `http://` or `https://`).
3. **User Dashboard & Analytics**:
   - Fetch paginated history of all short URLs created by the logged-in user.
   - Search user URLs by short code.
   - Retrieve top 5 most-clicked URLs for personal stats.
   - Delete short URL resources.
   - **Access Boundaries**: Authenticated users can only view, fetch, or delete URLs that belong to them (enforced via HTTP 403 Forbidden).
4. **Public Redirection & Click Counting**:
   - Public GET `/{shortCode}` endpoint.
   - Dynamically increments click counters in PostgreSQL.
   - Returns HTTP 302 Found response with the `Location` header pointing to the destination URL.

---

## Database Design

The database consists of two tables with a **One-to-Many** relationship:

### Users Table (`users`)
- `id` (Bigint, Primary Key, Auto-Increment)
- `name` (Varchar, Not Null)
- `email` (Varchar, Unique Index, Not Null)
- `password` (Varchar, Encrypted, Not Null)
- `created_at` (Timestamp, Not Null)

### Short URLs Table (`short_urls`)
- `id` (Bigint, Primary Key, Auto-Increment)
- `original_url` (Varchar(2048), Not Null)
- `short_code` (Varchar(50), Unique Index, Not Null)
- `click_count` (Integer, Default 0)
- `created_at` (Timestamp, Not Null)
- `user_id` (Bigint, Foreign Key referencing `users(id)`, Not Null)

---

## API Endpoints Reference

### Authentication (Public)
* `POST /auth/register` - Register a new user. Returns user details & JWT token.
* `POST /auth/login` - Authenticate credentials. Returns user details & JWT token.

### Redirect (Public)
* `GET /{shortCode}` - Redirects to the original destination URL, incrementing click counts.

### URLs (Protected - Requires `Authorization: Bearer <JWT_TOKEN>`)
* `POST /urls` - Shorten a URL. Accepts optional custom code.
* `GET /urls` - Retrieve all URLs owned by user (supports `page`, `size`, and `search` query parameters).
* `GET /urls/{id}` - View specific URL details.
* `DELETE /urls/{id}` - Delete a URL.
* `GET /urls/top` - Retrieve the top 5 most-clicked URLs for dashboard display.

---

## Folder Structure

```text
src/main/java/com/example/urlshortener/
├── UrlshortenerApplication.java     # Entrypoint
├── config/                          # Security configurations & JWT Filters
│   ├── JwtAuthenticationFilter.java
│   ├── JwtService.java
│   └── SecurityConfig.java
├── controller/                      # REST API Controllers
│   ├── AuthController.java
│   ├── RedirectController.java
│   └── UrlController.java
├── dto/                             # Data Transfer Objects (Requests/Responses)
├── entity/                          # JPA Database Entities (User, ShortUrl)
├── exception/                       # Custom Exceptions & Global handler (@RestControllerAdvice)
├── repository/                      # JPA Repository Interfaces
└── service/                         # Service Layer (Business Logic Orchestration)
```

---

## Setup & Run Instructions

### Prerequisites
1. **Java Development Kit (JDK) 21**
2. **PostgreSQL Database** (create a database named `url_shortener` on port `5432`)

### 1. Database Configuration
Open `src/main/resources/application.properties` and verify/update your credentials:
```properties
spring.datasource.url=jdbc:postgresql://localhost:5432/url_shortener
spring.datasource.username=your_postgres_username
spring.datasource.password=your_postgres_password
```

### 2. Compile & Run Tests
Verify compile and test status:
```bash
./mvnw clean test
```

### 3. Run the Server
Launch the Spring Boot development server on port 8080:
```bash
./mvnw spring-boot:run
```

### 4. Integration Testing
With the server running on `http://localhost:8080`, execute the automated integration test script:
```bash
chmod +x scratch/test_api.sh
./scratch/test_api.sh
```
This script will register users, create links, handle invalid parameters, test access boundaries, execute redirects, and delete entries, verifying the entire API lifecycle.
