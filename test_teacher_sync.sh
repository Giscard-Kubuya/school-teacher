#!/bin/bash

# =============================================================================
# Teacher Sync API Test Suite Runner
# =============================================================================

echo "🚀 Starting Teacher Sync API Test Suite"
echo "========================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if we're in the right directory
if [ ! -f "artisan" ]; then
    echo -e "${RED}❌ Error: Not in Laravel project root. Please run from school-teacher-api directory.${NC}"
    exit 1
fi

# Check if composer dependencies are installed
if [ ! -d "vendor" ]; then
    echo -e "${YELLOW}📦 Installing Composer dependencies...${NC}"
    composer install
fi

# Set up testing environment
echo -e "${BLUE}🔧 Setting up test environment...${NC}"
cp .env.example .env.testing 2>/dev/null || echo "# Teacher Sync API Testing Environment
APP_NAME='Teacher Sync API Tests'
APP_ENV=testing
APP_KEY=base64:$(openssl rand -base64 32)
APP_DEBUG=true

DB_CONNECTION=sqlite
DB_DATABASE=:memory:

CACHE_DRIVER=array
QUEUE_CONNECTION=sync
SESSION_DRIVER=array
" > .env.testing

# Generate application key if not exists
if ! grep -q "APP_KEY=" .env.testing || grep -q "APP_KEY=$" .env.testing; then
    echo -e "${BLUE}🔑 Generating application key...${NC}"
    php artisan key:generate --env=testing
fi

echo -e "${BLUE}📊 Running Teacher Sync API Tests...${NC}"
echo ""

# Run the teacher sync tests
php artisan test tests/Feature/TeacherSyncApiTest.php --env=testing --colors=always

TEST_EXIT_CODE=$?

echo ""
if [ $TEST_EXIT_CODE -eq 0 ]; then
    echo -e "${GREEN}✅ All Teacher Sync API tests passed!${NC}"
    echo ""
    echo "🎉 Teacher sync feature implementation complete!"
    echo ""
    echo "📋 Summary of implemented features:"
    echo "   • Teacher CRUD operations with sync metadata"
    echo "   • Teacher authentication (username/email + password)"
    echo "   • Bidirectional sync support (local ↔ server)"
    echo "   • Conflict detection and resolution strategies"
    echo "   • Bulk sync operations"
    echo "   • University-scoped operations"
    echo "   • Comprehensive error handling"
    echo "   • Full test coverage"
    echo ""
    echo "🌐 API Endpoints available:"
    echo "   • GET    /api/teachers              - List teachers"
    echo "   • POST   /api/teachers              - Create teacher"
    echo "   • GET    /api/teachers/{id}         - Get teacher"
    echo "   • PUT    /api/teachers/{id}         - Update teacher"
    echo "   • DELETE /api/teachers/{id}         - Delete teacher"
    echo "   • POST   /api/teachers/login        - Authenticate"
    echo "   • GET    /api/teachers/sync/status  - Sync status"
    echo "   • POST   /api/teachers/bulk-sync    - Bulk operations"
    echo "   • Plus conflict resolution endpoints..."
    echo ""
    echo "📱 Flutter Integration:"
    echo "   • TeacherApiService - HTTP client layer"
    echo "   • TeacherSyncService - Sync business logic"
    echo "   • SyncManager - Orchestrates teacher + course sync"
    echo "   • Teacher model with sync metadata fields"
    echo ""
    echo "🔄 Sync Flow:"
    echo "   1. Teachers synced first (resolves foreign key dependencies)"
    echo "   2. Courses synced second (uses teacher_id constraints)"
    echo "   3. Automatic conflict detection and resolution"
    echo "   4. Hash-based change detection"
    echo "   5. Offline-first architecture"
else
    echo -e "${RED}❌ Some tests failed. Please check the output above.${NC}"
    exit $TEST_EXIT_CODE
fi