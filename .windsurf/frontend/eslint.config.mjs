// @ts-check
/*
 * Starter ESLint flat config for the spec-driven harness (Angular track).
 * Copy to <app>/eslint.config.mjs (done by /wire-harness when an Angular app is detected)
 * and delete any eslint.config.js that `ng add angular-eslint` generated — ESLint loads
 * eslint.config.js first, so leaving it in place silently disables this file.
 *
 * Dev dependencies: eslint, @eslint/js, typescript-eslint, angular-eslint, eslint-plugin-sonarjs.
 *
 * Like .windsurf/maven/checkstyle.xml, this file encodes toolkit conventions as lint errors
 * instead of agent prose. Add project rules below; never delete the toolkit rules — freeze
 * brownfield violations with per-file overrides + an ADR instead.
 */
import eslint from '@eslint/js';
import { defineConfig } from 'eslint/config';
import tseslint from 'typescript-eslint';
import angular from 'angular-eslint';
import sonarjs from 'eslint-plugin-sonarjs';

// Toolkit rule: tests are never focused or skipped to force green.
const FOCUSED_OR_SKIPPED_TESTS = [
  ...['fdescribe', 'fit', 'xdescribe', 'xit', 'xtest'].map((name) => ({
    selector: `CallExpression[callee.name='${name}']`,
    message: `Do not commit ${name}(): tests are never focused or skipped to force green.`,
  })),
  {
    selector:
      "CallExpression[callee.type='MemberExpression'][callee.object.name=/^(describe|it|test)$/][callee.property.name=/^(only|skip|todo)$/]",
    message: 'Do not commit .only/.skip/.todo: tests are never focused or skipped to force green.',
  },
];

export default defineConfig([
  {
    files: ['**/*.ts'],
    extends: [
      eslint.configs.recommended,
      tseslint.configs.recommended,
      tseslint.configs.stylistic,
      // Includes prefer-standalone, prefer-inject, and OnPush change detection.
      angular.configs.tsRecommended,
    ],
    processor: angular.processInlineTemplates,
    plugins: { sonarjs },
    rules: {
      // Adjust the prefix to the project's selector prefix.
      '@angular-eslint/component-selector': ['error', { type: 'element', prefix: 'app', style: 'kebab-case' }],
      '@angular-eslint/directive-selector': ['error', { type: 'attribute', prefix: 'app', style: 'camelCase' }],

      // Toolkit rule: signal-based APIs (signal queries/inputs, output()).
      '@angular-eslint/prefer-signals': 'error',
      '@angular-eslint/prefer-output-emitter-ref': 'error',

      // Toolkit rule: typed models and API contracts.
      '@typescript-eslint/no-explicit-any': 'error',

      // Toolkit rule: a string literal repeated in the same file must be a named constant
      // (mirrors Checkstyle MultipleStringLiterals; strings under 10 characters are ignored).
      'sonarjs/no-duplicate-string': ['error', { threshold: 2 }],
    },
  },
  {
    // Toolkit rule: components never call HTTP directly or hardcode API URLs — route through services.
    files: ['**/*.component.ts'],
    rules: {
      'no-restricted-imports': [
        'error',
        {
          paths: [
            {
              name: '@angular/common/http',
              importNames: ['HttpClient', 'httpResource'],
              message: 'Components call APIs through an injected service, not HttpClient/httpResource directly.',
            },
          ],
        },
      ],
      'no-restricted-syntax': [
        'error',
        {
          selector: 'Literal[value=/^https?:\\/\\//]',
          message: 'No hardcoded URLs in components; put endpoints in a service or environment config.',
        },
        {
          selector: 'TemplateElement[value.raw=/^https?:\\/\\//]',
          message: 'No hardcoded URLs in components; put endpoints in a service or environment config.',
        },
      ],
    },
  },
  {
    files: ['**/*.spec.ts'],
    rules: {
      'no-restricted-syntax': ['error', ...FOCUSED_OR_SKIPPED_TESTS],
    },
  },
  {
    files: ['**/*.html'],
    extends: [
      angular.configs.templateRecommended,
      // Toolkit rule: accessible templates (labels, alt text, keyboard support, valid ARIA).
      angular.configs.templateAccessibility,
    ],
    rules: {
      // Toolkit rule: semantic, keyboard-reachable controls.
      '@angular-eslint/template/button-has-type': 'error',
      '@angular-eslint/template/no-positive-tabindex': 'error',
    },
  },
]);
