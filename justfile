migrate name="create migration":
    @test -f build/sqlite_migrator/bundle/bin/sqlite_migrator || just migrate-build
    ./build/sqlite_migrator/bundle/bin/sqlite_migrator "{{name}}"
    
migrate-dev name="create migration":
    dart run sqlite_migrator/sqlite_migrator.dart "{{name}}"

migrate-build:
    dart build cli -t sqlite_migrator/sqlite_migrator.dart -o build/sqlite_migrator

gen:
    dart run build_runner build -d

# run the tests affected by changes since the branch left base
test-changed base="origin/main":
    dart tool/test_changed.dart "{{base}}"
