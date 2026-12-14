---
name: bilingual-i18n-workflow
description: Use for bilingual i18n (EN/JA). Manages translation keys and content parity in React/TypeScript projects.
allowed-tools: Read, Write, Grep, Glob, Bash
---

# Bilingual I18n Workflow

## Overview

Systematic internationalization workflow for English/Japanese bilingual projects, covering translation key management, content parity verification, and language-specific feature implementation. Optimized for React + i18n frameworks.

## When to Use This Skill

Invoke this skill when:
- Adding new UI text that needs translation
- User mentions "i18n", "translation", "Japanese", or "bilingual"
- Implementing language-specific features
- Updating existing translations
- Reviewing i18n content parity

## I18n Project Structure

```
src/i18n/
├── en/
│   ├── common.ts      # Shared translations
│   ├── product.ts     # Product-specific
│   ├── checkout.ts    # Checkout flow
│   └── errors.ts      # Error messages
├── ja/
│   ├── common.ts      # 共通翻訳
│   ├── product.ts     # 商品関連
│   ├── checkout.ts    # チェックアウト
│   └── errors.ts      # エラーメッセージ
└── index.ts           # i18n configuration
```

## Workflow

### Step 1: Identify Translation Scope

Before adding translations, determine:
- **Feature area**: Which i18n file? (`common.ts`, `product.ts`, etc.)
- **Translation type**: UI label, description, error message, validation
- **Context**: Where will this text appear?

### Step 2: Create Translation Keys

**Key Naming Convention:**
```typescript
// ✅ Good: Descriptive, hierarchical
'checkout.shipping.note.america'
'product.features.heading'
'nav.dakis'
'errors.payment.failed'

// ❌ Bad: Generic, flat
'text1'
'message'
'label'
```

**Key Structure:**
```
{feature}.{component}.{element}.{detail}
│         │           │         └─ Specific detail (optional)
│         │           └─ UI element type
│         └─ Component name
└─ Feature area
```

### Step 3: Add English Translation

```typescript
// src/i18n/en/common.ts
export default {
  nav: {
    home: 'Home',
    shop: 'Shop',
    dakis: 'Dakis',
    series: 'Series',
    artists: 'Artists',
  },
  product: {
    features: {
      heading: 'Product Features',
      items: [
        'Premium 2WT fabric',
        'Original artwork',
        'High-quality printing',
      ],
    },
  },
} as const;
```

### Step 4: Add Japanese Translation (Content Parity)

```typescript
// src/i18n/ja/common.ts
export default {
  nav: {
    home: 'ホーム',
    shop: 'ショップ',
    dakis: '抱き枕',
    series: 'シリーズ',
    artists: 'アーティスト',
  },
  product: {
    features: {
      heading: '商品の特徴',
      items: [
        'プレミアム2WTファブリック',
        'オリジナルアートワーク',
        '高品質プリント技術',
      ],
    },
  },
} as const;
```

**Content Parity Checklist:**
- [ ] Same key structure in both files
- [ ] Same number of array items
- [ ] Equivalent meaning (not literal translation)
- [ ] Natural phrasing in both languages

### Step 5: Use in Components

```tsx
import { useTranslation } from '../hooks/useTranslation';

function ProductCard({ product }: Props) {
  const { t } = useTranslation();

  return (
    <div className="product-card">
      <h3>{t('product.features.heading')}</h3>
      <ul>
        {t('product.features.items').map((item, i) => (
          <li key={i}>{item}</li>
        ))}
      </ul>
    </div>
  );
}
```

### Step 6: Verify Translations

```bash
# Check for missing translations
npm run i18n:check

# Test both languages
# EN: http://localhost:3000/en/products
# JA: http://localhost:3000/ja/products
```

## Common Patterns

### Pattern 1: Simple Text

```typescript
// EN
'button.submit': 'Submit'

// JA
'button.submit': '送信'

// Usage
<button>{t('button.submit')}</button>
```

### Pattern 2: Interpolated Text

```typescript
// EN
'greeting': 'Hello, {name}!'

// JA
'greeting': 'こんにちは、{name}さん！'

// Usage
t('greeting', { name: user.name })
```

### Pattern 3: Pluralization

```typescript
// EN
'items': {
  zero: 'No items',
  one: '1 item',
  other: '{count} items',
}

// JA
'items': {
  zero: '商品なし',
  one: '商品1点',
  other: '商品{count}点',
}

// Usage
t('items', { count: cart.length })
```

### Pattern 4: Rich Text with Links

```tsx
// EN
'checkout.shipping.note.america': (
  <>
    US shipping requires extra customs duties.{' '}
    <a href="mailto:support@example.com">Contact Us</a> before ordering.
  </>
)

// JA
'checkout.shipping.note.america': (
  <>
    アメリカ配送は追加関税が必要です。注文前に{' '}
    <a href="mailto:support@example.com">お問い合わせ</a>ください。
  </>
)

// Usage (React component, not string)
{t('checkout.shipping.note.america')}
```

## Translation Best Practices

### 1. Avoid Hardcoded Text

```tsx
// ❌ Bad: Hardcoded English
<button>Submit Order</button>

// ✅ Good: Translated
<button>{t('button.submitOrder')}</button>
```

### 2. Keep Keys Organized

```typescript
// ✅ Good: Grouped by feature
export default {
  checkout: {
    title: 'Checkout',
    shipping: { /* ... */ },
    payment: { /* ... */ },
  },
  cart: {
    title: 'Shopping Cart',
    empty: 'Your cart is empty',
  },
};

// ❌ Bad: Flat structure
export default {
  checkoutTitle: 'Checkout',
  cartTitle: 'Shopping Cart',
  // Hard to navigate when scaled
};
```

### 3. Use Type Safety

```typescript
// src/i18n/en/common.ts
export default {
  nav: {
    home: 'Home',
  },
} as const;

// TypeScript will enforce key existence
t('nav.home');    // ✅ Valid
t('nav.invalid'); // ❌ Type error
```

### 4. Handle Missing Translations Gracefully

```typescript
// Fallback to English if Japanese translation missing
function useTranslation() {
  const { language } = useContext(LanguageContext);

  return {
    t: (key: string, params?: Record<string, any>) => {
      const value = get(translations[language], key);
      return value || get(translations.en, key) || key;
    },
  };
}
```

## Language-Specific Features

### Date/Time Formatting

```typescript
// src/utils/formatDate.ts
export function formatDate(date: Date, language: 'en' | 'ja'): string {
  if (language === 'ja') {
    return date.toLocaleDateString('ja-JP', {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
    });
    // 2026年1月16日
  }

  return date.toLocaleDateString('en-US', {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  });
  // January 16, 2026
}
```

### Currency Formatting

```typescript
export function formatPrice(amount: number, currency: 'USD' | 'JPY', language: 'en' | 'ja'): string {
  const formatter = new Intl.NumberFormat(language === 'ja' ? 'ja-JP' : 'en-US', {
    style: 'currency',
    currency,
  });

  return formatter.format(amount);
  // USD: $74.99
  // JPY: ¥7,499
}
```

### Number Formatting

```typescript
export function formatNumber(num: number, language: 'en' | 'ja'): string {
  return num.toLocaleString(language === 'ja' ? 'ja-JP' : 'en-US');
  // EN: 1,234,567
  // JA: 1,234,567 (same for numbers)
}
```

## Verification Checklist

Before committing i18n changes:

- [ ] Both EN and JA files updated
- [ ] Key structure matches exactly
- [ ] Array lengths match
- [ ] No hardcoded text in components
- [ ] Type safety maintained (`as const`)
- [ ] Tested in both languages
- [ ] Natural phrasing (not literal translation)
- [ ] Special characters handled correctly
- [ ] Links/formatting preserved in both versions

## Common Issues & Solutions

### Issue: Missing Translation Keys

```bash
# Find missing keys
diff <(grep -o "'[^']*':" src/i18n/en/common.ts | sort) \
     <(grep -o "'[^']*':" src/i18n/ja/common.ts | sort)
```

### Issue: Inconsistent Array Lengths

```typescript
// ❌ Problem: Different lengths
// EN
items: ['A', 'B', 'C']
// JA
items: ['A', 'B']  // Missing translation!

// ✅ Solution: Match lengths
// JA
items: ['A', 'B', 'C']
```

### Issue: Type Errors After Adding Keys

```bash
# Regenerate type definitions
npm run i18n:types

# Or restart TypeScript server
# In VSCode: Cmd+Shift+P → "TypeScript: Restart TS Server"
```

## Quick Reference

```bash
# Add new translation
# 1. Edit src/i18n/en/{file}.ts
# 2. Edit src/i18n/ja/{file}.ts (mirror structure)
# 3. Use in component: t('key.path')

# Verify translations
npm run i18n:check

# Test both languages
# EN: /en/page
# JA: /ja/page

# Format translation files
npm run format
```
