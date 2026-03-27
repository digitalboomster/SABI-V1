# Savvy Bee Invest (SABI)

AI-powered robo-advisory platform for Nigerian investors.

## Overview

Savvy Bee Invest is a production-grade Flutter application that provides personalized investment recommendations, behavioral finance interventions, and explainable AI insights for Nigerian investors.

## Features

### Core Features
- **AI Risk Profiling**: Multi-dimensional risk assessment with conversational AI
- **Portfolio Builder**: AI-optimized portfolio recommendations based on risk profile
- **Explainable AI (XAI)**: Transparent explanations of all AI recommendations
- **Behavioral Interventions**: Proactive AI-powered messages to prevent costly mistakes
- **Stress Testing**: Scenario analysis (2008 crash, COVID, inflation, tech crash)
- **Portfolio Health Score**: Multi-dimensional health metrics with Bee Hive visualization
- **Portfolio Analytics**: Performance tracking with Investopedia-style mock portfolio

### Technical Features
- **Production-Grade Architecture**: Repository pattern, provider-based state management
- **Error Handling & Resilience**: Retry logic, circuit breakers, offline queue
- **Performance Optimization**: Lazy loading, pagination, background processing
- **AI Integration**: OpenAI/ChatGPT for personalized responses and explanations
- **Caching**: AI response caching and offline-first support

## Setup

### Prerequisites
- Flutter SDK >=3.0.0
- iOS 13.0+ or Android API 21+
- OpenAI API key (optional, for AI features)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd "LETS TRY THIS AGAIN"
```

2. Install dependencies:
```bash
flutter pub get
```

3. Configure environment variables:
```bash
# Create .env file in root directory
cp .env.example .env

# Add your OpenAI API key
OPENAI_API_KEY=your_api_key_here
```

4. Run the app:
```bash
flutter run
```

## Architecture

### State Management
- **Provider**: State management for portfolio, insights, and dashboard
- **Repository Pattern**: Data access abstraction
- **LoadState**: Sealed classes for loading states (loading, success, error, empty)

### Services
- **OpenAIService**: OpenAI API client with retry logic and circuit breaker
- **NetworkService**: Network connectivity detection
- **OfflineQueueService**: Offline operation queue
- **AICacheService**: AI response caching

### Error Handling
- **AppException**: Custom exception hierarchy
- **RetryHelper**: Exponential backoff retry logic
- **CircuitBreaker**: Circuit breaker pattern for API protection

### Performance
- **PaginationHelper**: Pagination utilities
- **LazyLoader**: Lazy loading widgets
- **ComputeHelper**: Background processing with isolates

## Project Structure

```
lib/
├── core/
│   ├── config/          # App configuration
│   ├── errors/          # Exception classes
│   ├── interfaces/      # Repository interfaces
│   ├── models/          # Core data models
│   ├── providers/       # State management
│   ├── services/        # Core services
│   ├── theme/           # App theme and styling
│   └── utils/           # Utility classes
├── features/
│   ├── auth/            # Authentication
│   ├── onboarding/      # User onboarding
│   ├── risk_profiling/  # Risk assessment
│   ├── portfolio/       # Portfolio management
│   ├── behavioral_intervention/  # Behavioral interventions
│   ├── xai/             # Explainable AI
│   ├── stress_testing/  # Stress testing
│   ├── portfolio_health/# Health score
│   ├── goals/           # Investment goals
│   ├── insights/        # AI insights
│   ├── dashboard/       # Main dashboard
│   └── navigation/      # Navigation
└── widgets/             # Reusable widgets
```

## Testing

Run tests:
```bash
flutter test
```

Run with coverage:
```bash
flutter test --coverage
```

## Documentation

- API documentation: See inline code comments
- Architecture: See `docs/` folder
- Technical implementation: See `docs/TECHNICAL_IMPLEMENTATION_GUIDE.md`

## License

Private - All rights reserved

## Support

For issues or questions, contact the development team.
