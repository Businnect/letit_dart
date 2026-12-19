import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:letit/letit.dart';
import 'package:letit/schemas/schemas.dart';
import 'package:test/test.dart';

const created = '{"public_id":"p1","link":"/post/p1"}';
const row =
    '{"title":"T","slug":"t","body":"B","category":"GUIDE","summary":"","cover":null,"is_featured":false,"is_unlisted":false,"language":"en","updated_at":null,"author":null,"published_at":"2026-12-01T00:00:00"}';

/// The last request: method with path, headers and body.
late String line;
late Map<String, String> headers;
late String body;

/// A client whose calls never leave the process and always get this answer.
LetItClient mock(int status, String answer) => LetItClient(
      baseURL: 'https://x.test/',
      apiKey: 'test-token',
      httpClient: MockClient.streaming((request, stream) async {
        final url = request.url;
        line =
            '${request.method} ${url.path}${url.hasQuery ? '?${url.query}' : ''}';
        headers = request.headers;
        body = utf8.decode(await stream.toBytes());
        return http.StreamedResponse(Stream.value(utf8.encode(answer)), status);
      }),
    );

String field(String name, String value) => 'name="$name"\r\n\r\n$value\r\n';

final logo = FilePayload(
  filename: 'a.png',
  bytes: Uint8List.fromList([97, 98, 99]),
  mimeType: 'image/png',
);

void main() {
  test('micropost create sends a form with the token', () async {
    final post = await mock(201, created)
        .micropost
        .create(title: 'Hello', body: 'First');
    expect([post.publicId, post.link], ['p1', '/post/p1']);
    expect(line, 'POST /api/v1/client/micropost');
    expect(headers['USER-API-TOKEN'], 'test-token');
    expect(headers['User-Agent'], 'LetIt-Dart-SDK/1.0');
    expect(
      body,
      allOf(
        contains(field('title', 'Hello')),
        contains(field('post_type', 'TEXT')),
        contains(field('allow_comments', 'true')),
        contains(field('is_draft', 'false')),
      ),
    );
  });

  test('micropost create sends a file', () async {
    await mock(201, created)
        .micropost
        .create(body: 'Nice', postType: PostType.media, file: logo);
    expect(body, contains('name="file"; filename="a.png"\r\n\r\nabc\r\n'));
  });

  test('micropost delete and vote name the post in the body', () async {
    await mock(204, '').micropost.delete('p1');
    expect([line, body],
        ['DELETE /api/v1/client/micropost', '{"public_id":"p1"}']);
    final vote =
        await mock(200, '{"user_voted":true}').micropost.vote(publicId: 'p1');
    expect(vote.userVoted, isTrue);
    expect([line, body],
        ['PATCH /api/v1/client/micropost/vote', '{"public_id":"p1"}']);
  });

  test('job create and delete', () async {
    final job = await mock(201, '{"slug":"dev-acme"}').job.createWithCompany(
          companyName: 'Acme',
          companyDescription: 'Tools',
          companyWebsite: 'https://acme.example',
          jobTitle: 'Dev',
          jobDescription: 'Code',
          jobHowToApply: 'By mail',
          companyLogo: logo,
          jobLocation: JobLocation.hybrid,
        );
    expect([job.slug, line], ['dev-acme', 'POST /api/v1/client/job']);
    expect(
      body,
      allOf(
        contains(field('company_name', 'Acme')),
        contains(field('job_location', 'HYBRID')),
        contains('name="company_logo"; filename="a.png"'),
      ),
    );
    await mock(204, '').job.delete('dev-acme');
    expect([line, body], ['DELETE /api/v1/client/job', '{"slug":"dev-acme"}']);
  });

  test('job values are the ones the server reads', () {
    expect(JobType.fullTime.value, 'FULLTIME');
    expect(JobCategory.humanResource.value, 'HUMANRESOURCE');
    expect(JobCategory.others.value, 'ELSE');
    expect(
        JobExperienceLevel.noExperienceRequired.value, 'NOEXPERIENCEREQUIRED');
    expect(JobStatus.pendingReview.value, 'PENDING_REVIEW');
  });

  test('blog list and get', () async {
    final page =
        await mock(200, '{"list":[$row],"total_list":1,"total_pages":1}')
            .blog
            .list(category: 'GUIDE', limit: 5);
    expect([page.totalList, page.list.first.title], [1, 'T']);
    expect(line, 'GET /api/v1/client/admin/blog/list?category=GUIDE&limit=5');
    expect((await mock(200, row).blog.getBySlug(slug: 't'))?.slug, 't');
    expect(line, 'GET /api/v1/client/admin/blog?slug=t');
    expect(await mock(200, 'null').blog.getBySlug(slug: 'none'), isNull);
  });

  test('an error carries the message of the API', () async {
    await expectLater(
      mock(401, '{"detail":"USER-API-TOKEN is not valid"}').blog.list(),
      throwsA(
        predicate(
          (e) =>
              e.toString().contains('api error: USER-API-TOKEN is not valid'),
        ),
      ),
    );
  });

  final token = Platform.environment['LETIT_TEST_TOKEN'];
  test(
    'live smoke, read only',
    () async {
      final client =
          LetItClient(baseURL: 'https://api.letit.com', apiKey: token!);
      expect((await client.blog.list(limit: 1)).totalList, isNonNegative);
    },
    skip: token == null ? 'LETIT_TEST_TOKEN not set' : false,
  );
}
