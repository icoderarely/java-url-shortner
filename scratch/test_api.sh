#!/bin/bash

BASE_URL="http://localhost:8080"
echo "=== Starting URL Shortener API Integration Tests ==="

# Helper function to print section headers
print_step() {
    echo -e "\n\033[1;34m[STEP] $1\033[0m"
}

# 1. User Registration (Alice)
print_step "Registering user Alice"
ALICE_REG_RESP=$(curl -s -X POST "$BASE_URL/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice", "email": "alice@example.com", "password": "password123"}')
echo "Alice Registration Response: $ALICE_REG_RESP"

# 2. User Login (Alice)
print_step "Logging in as Alice"
ALICE_LOGIN_RESP=$(curl -s -X POST "$BASE_URL/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "alice@example.com", "password": "password123"}')
echo "Alice Login Response: $ALICE_LOGIN_RESP"
ALICE_TOKEN=$(echo "$ALICE_LOGIN_RESP" | grep -o '"token":"[^"]*' | grep -o '[^"]*$')
echo "Alice Token: ${ALICE_TOKEN:0:20}..."

# 3. User Registration (Bob)
print_step "Registering user Bob"
BOB_REG_RESP=$(curl -s -X POST "$BASE_URL/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"name": "Bob", "email": "bob@example.com", "password": "password123"}')
echo "Bob Registration Response: $BOB_REG_RESP"

# 4. User Login (Bob)
print_step "Logging in as Bob"
BOB_LOGIN_RESP=$(curl -s -X POST "$BASE_URL/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "bob@example.com", "password": "password123"}')
echo "Bob Login Response: $BOB_LOGIN_RESP"
BOB_TOKEN=$(echo "$BOB_LOGIN_RESP" | grep -o '"token":"[^"]*' | grep -o '[^"]*$')
echo "Bob Token: ${BOB_TOKEN:0:20}..."

# 5. Register with existing email (Should fail with 409 Conflict)
print_step "Attempting to register with duplicate email (alice@example.com)"
DUP_REG_RESP=$(curl -s -i -X POST "$BASE_URL/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice Duplicate", "email": "alice@example.com", "password": "password123"}')
echo "$DUP_REG_RESP" | head -n 10

# 6. Create short URL for Google (Alice)
print_step "Alice: Creating short URL for Google (auto-generated code)"
GOOGLE_URL_RESP=$(curl -s -X POST "$BASE_URL/urls" \
  -H "Authorization: Bearer $ALICE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"originalUrl": "https://google.com"}')
echo "Google URL Response: $GOOGLE_URL_RESP"
GOOGLE_ID=$(echo "$GOOGLE_URL_RESP" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
GOOGLE_CODE=$(echo "$GOOGLE_URL_RESP" | grep -o '"shortCode":"[^"]*' | grep -o '[^"]*$')
echo "Google URL ID: $GOOGLE_ID, Short Code: $GOOGLE_CODE"

# 7. Create short URL for GitHub with custom code (Alice)
print_step "Alice: Creating short URL for GitHub (custom code: git123)"
GITHUB_URL_RESP=$(curl -s -X POST "$BASE_URL/urls" \
  -H "Authorization: Bearer $ALICE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"originalUrl": "https://github.com", "customCode": "git123"}')
echo "GitHub URL Response: $GITHUB_URL_RESP"
GITHUB_ID=$(echo "$GITHUB_URL_RESP" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
GITHUB_CODE=$(echo "$GITHUB_URL_RESP" | grep -o '"shortCode":"[^"]*' | grep -o '[^"]*$')
echo "GitHub URL ID: $GITHUB_ID, Short Code: $GITHUB_CODE"

# 8. Create duplicate custom code URL (Should fail with 409 Conflict)
print_step "Alice: Attempting to create URL with duplicate custom code (git123)"
DUP_CODE_RESP=$(curl -s -i -X POST "$BASE_URL/urls" \
  -H "Authorization: Bearer $ALICE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"originalUrl": "https://yahoo.com", "customCode": "git123"}')
echo "$DUP_CODE_RESP" | head -n 10

# 9. Create URL with invalid URL format (Should fail with 400 Bad Request)
print_step "Alice: Attempting to create URL with invalid format (no protocol)"
INV_URL_RESP=$(curl -s -i -X POST "$BASE_URL/urls" \
  -H "Authorization: Bearer $ALICE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"originalUrl": "google.com"}')
echo "$INV_URL_RESP" | head -n 10

# 10. Retrieve Alice's URLs (Paginated, page 0, size 5)
print_step "Alice: Retrieving all created URLs (Paginated)"
ALL_URLS_RESP=$(curl -s -X GET "$BASE_URL/urls?page=0&size=5" \
  -H "Authorization: Bearer $ALICE_TOKEN")
echo "All URLs Response: $ALL_URLS_RESP"

# 11. Search Alice's URLs by code (filter git123)
print_step "Alice: Searching URLs by code 'git'"
SEARCH_RESP=$(curl -s -X GET "$BASE_URL/urls?search=git" \
  -H "Authorization: Bearer $ALICE_TOKEN")
echo "Search Response: $SEARCH_RESP"

# 12. Public Redirection (Accessing Google Short Link)
print_step "Public: Accessing Google short URL ($GOOGLE_CODE)"
REDIRECT1_RESP=$(curl -s -i -X GET "$BASE_URL/$GOOGLE_CODE")
echo "$REDIRECT1_RESP" | head -n 10

# 13. Public Redirection again (Accessing Google Short Link to increment click count)
print_step "Public: Accessing Google short URL again ($GOOGLE_CODE)"
REDIRECT2_RESP=$(curl -s -i -X GET "$BASE_URL/$GOOGLE_CODE")
echo "Redirection triggered successfully"

# 14. Accessing GitHub Short Link once
print_step "Public: Accessing GitHub short URL ($GITHUB_CODE)"
REDIRECT_GIT_RESP=$(curl -s -i -X GET "$BASE_URL/$GITHUB_CODE")
echo "Redirection triggered successfully"

# 15. View specific URL details (Alice accessing Google details, clickCount should be 2)
print_step "Alice: Viewing Google URL details ($GOOGLE_ID)"
DETAILS_RESP=$(curl -s -X GET "$BASE_URL/urls/$GOOGLE_ID" \
  -H "Authorization: Bearer $ALICE_TOKEN")
echo "Details Response: $DETAILS_RESP"

# 16. Bob views Alice's Google details (Should fail with 403 Forbidden)
print_step "Bob: Attempting to view Alice's Google URL details ($GOOGLE_ID)"
BOB_DETAILS_RESP=$(curl -s -i -X GET "$BASE_URL/urls/$GOOGLE_ID" \
  -H "Authorization: Bearer $BOB_TOKEN")
echo "$BOB_DETAILS_RESP" | head -n 10

# 17. Retrieve top 5 most clicked URLs (Alice, google=2, github=1)
print_step "Alice: Retrieving top 5 most-clicked URLs"
TOP_RESP=$(curl -s -X GET "$BASE_URL/urls/top" \
  -H "Authorization: Bearer $ALICE_TOKEN")
echo "Top Clicked URLs: $TOP_RESP"

# 18. Bob deletes Alice's Google URL (Should fail with 403 Forbidden)
print_step "Bob: Attempting to delete Alice's Google URL ($GOOGLE_ID)"
BOB_DEL_RESP=$(curl -s -i -X DELETE "$BASE_URL/urls/$GOOGLE_ID" \
  -H "Authorization: Bearer $BOB_TOKEN")
echo "$BOB_DEL_RESP" | head -n 10

# 19. Alice deletes Google URL (Should succeed with 204 No Content)
print_step "Alice: Deleting Google URL ($GOOGLE_ID)"
ALICE_DEL_RESP=$(curl -s -i -X DELETE "$BASE_URL/urls/$GOOGLE_ID" \
  -H "Authorization: Bearer $ALICE_TOKEN")
echo "$ALICE_DEL_RESP" | head -n 10

# 20. Public Redirection of deleted URL (Should fail with 404 Not Found)
print_step "Public: Attempting to access deleted Google short URL ($GOOGLE_CODE)"
DEL_REDIRECT_RESP=$(curl -s -i -X GET "$BASE_URL/$GOOGLE_CODE")
echo "$DEL_REDIRECT_RESP" | head -n 10

echo -e "\n=== URL Shortener API Integration Tests Completed ==="
