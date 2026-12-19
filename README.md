# LetIt Dart SDK

A professional Dart client for the LetIt API, featuring high-performance support for **Microposts** and **Job** management.

## API Documentation

For detailed information on the underlying REST API, endpoints, and authentication schemas, please visit the official documentation:

- **API Reference**: https://api.letit.com/docs/client/

## Features

- **Job Management**: Full support for creating job postings with company logos, descriptions, and metadata.
- **Micropost System**: Create text posts or file-based updates with attachment support.
- **HTTP Client Support**: Built on `package:http` with centralized authentication and API error handling.

## Installation

```bash
dart pub add letit
```

## Quick Start

### Initialize the Client

The client can be initialized with an explicit API key and base URL.

```dart
import 'package:letit/letit.dart';

void main() {
  // Pass the API key and Base URL
  final client = LetItClient(
    apiKey: 'your-api-token',
    baseURL: 'https://api.letit.com',
  );
}
```

### Create a Job with a Company Logo

The SDK handles multipart form construction and file uploads automatically.

```dart
import 'dart:io';

import 'package:letit/letit.dart';
import 'package:letit/schemas/schemas.dart';

Future<void> main() async {
  final client = LetItClient(
    apiKey: 'your-api-token',
    baseURL: 'https://api.letit.com',
  );

  final logoFile = File('logo.png');
  final logoPayload = FilePayload(
    filename: 'logo.png',
    bytes: await logoFile.readAsBytes(),
    mimeType: 'image/png',
  );

  final response = await client.job.createWithCompany(
    companyName: 'Acme Corp',
    companyDescription: 'Building next-gen developer tools.',
    companyWebsite: 'https://acme.example',
    jobTitle: 'Senior Dart Developer',
    jobDescription: 'Building production SDKs and integrations.',
    jobHowToApply: 'https://acme.example/careers',
    companyLogo: logoPayload,
    jobLocation: JobLocation.remote,
  );

  print('Job created successfully: ${response.slug}');
}
```

### Create a Micropost

Create a post with a title and a body.

```dart
import 'package:letit/letit.dart';
import 'package:letit/schemas/schemas.dart';

Future<void> main() async {
  final client = LetItClient(
    apiKey: 'your-api-token',
    baseURL: 'https://api.letit.com',
  );

  final response = await client.micropost.create(
    title: 'New Update',
    body: 'The Dart SDK is now live!',
    postType: PostType.text,
  );

  print('Post created with ID: ${response.publicId}');
}
```

### Vote on a Micropost

Toggle vote status for a micropost by its public ID.

```dart
import 'package:letit/letit.dart';

Future<void> main() async {
  final client = LetItClient(
    apiKey: 'your-api-token',
    baseURL: 'https://api.letit.com',
  );

  final vote = await client.micropost.vote(publicId: 'public-id-here');
  print('User voted: ${vote.userVoted}');
}
```

### Get Public Admin Blog by Slug

Fetch a public admin article by its unique slug.

```dart
import 'package:letit/letit.dart';

Future<void> main() async {
  final client = LetItClient(
    apiKey: 'your-api-token',
    baseURL: 'https://api.letit.com',
  );

  final blog = await client.blog.getBySlug(slug: 'my-blog-slug');
  if (blog == null) {
    print('Blog not found');
    return;
  }

  print('Title: ${blog.title}');
}
```

## What the Server Needs

- A post needs a title.
- A job needs a company logo, sent as an image. Without one the server answers `Missing required field: company_logo`.
- Create an API token in [your developer settings](https://letit.com/settings/developer).

## Tests

```bash
dart test
```

The tests use a local mock and send nothing to LetIt. Set `LETIT_TEST_TOKEN` to also run one live test, which only reads the list of published articles.

## License

MIT
