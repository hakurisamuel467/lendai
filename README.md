## 🤖 Project Overview

LendAI is an AI-powered loan oracle smart contract built on the Stacks blockchain using Clarity. It predicts borrower repayment probability using advanced risk assessment algorithms to help lenders make data-driven decisions.

## 🎯 Key Features

### Core Functionality
- **AI-Driven Risk Assessment**: Advanced algorithms evaluate borrower creditworthiness
- **Real-time Loan Predictions**: Generate repayment probability scores (0-100%)
- **Dynamic Risk Categorization**: Automatically classify loans as low, medium, or high risk
- **Borrower Profile Management**: Comprehensive credit and financial history tracking
- **Performance Analytics**: Track actual vs predicted loan outcomes for continuous model improvement

### Risk Assessment Factors
- Credit score analysis (300-850 range)
- Income stability evaluation
- Debt-to-income ratio calculations
- Employment history verification
- Historical loan performance tracking
- Default rate analysis

## 🏗️ Smart Contract Architecture

### Data Structures

#### Borrower Profiles
```clarity
{
  credit-score: uint,           // 300-850 credit score
  income: uint,                 // Annual income
  debt-to-income-ratio: uint,   // Percentage (0-100)
  employment-history: uint,     // Months of employment
  loan-history-count: uint,     // Number of previous loans
  default-count: uint,          // Number of defaults
  total-repaid: uint,          // Total amount repaid historically
  last-updated: uint,          // Last profile update block
  is-active: bool              // Profile status
}
```

#### Loan Applications
```clarity
{
  borrower: principal,          // Borrower's wallet address
  amount: uint,                // Requested loan amount
  purpose: string-ascii,       // Loan purpose description
  term-months: uint,           // Loan term in months
  requested-rate: uint,        // Requested interest rate (basis points)
  application-time: uint,      // Application timestamp
  status: string-ascii,        // Application status
  risk-factors: list           // Identified risk factors
}
```

#### AI Predictions
```clarity
{
  repayment-probability: uint,  // Predicted repayment chance (0-100%)
  risk-category: string-ascii,  // "low", "medium", or "high"
  confidence-score: uint,       // AI confidence level (0-100%)
  prediction-factors: list,     // Key factors influencing prediction
  recommended-rate: uint,       // AI-suggested interest rate
  max-loan-amount: uint,        // Maximum recommended loan amount
  prediction-time: uint,        // Prediction timestamp
  model-version: string-ascii   // AI model version used
}
```

## 📊 Risk Assessment Logic

### Credit Score Impact
- **Excellent (750-850)**: Base risk score
- **Good (700-749)**: Slight risk increase
- **Fair (650-699)**: Moderate risk increase
- **Poor (600-649)**: High risk increase
- **Very Poor (300-599)**: Maximum risk penalty

### Risk Thresholds
- **High Risk**: ≤30% repayment probability
- **Medium Risk**: 31-70% repayment probability
- **Low Risk**: >70% repayment probability

### Interest Rate Adjustments
- **Low Risk**: Base rate + 1% premium
- **Medium Risk**: Base rate + 4% premium
- **High Risk**: Base rate + 8% premium

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing
- Node.js and npm (for testing)

### Installation
```bash
# Clone the project
git clone <repository-url>
cd lendai

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

## 📝 Usage Examples

### 1. Register Borrower Profile
```clarity
(contract-call? .loan-oracle register-borrower-profile
  u720      ;; credit-score
  u75000    ;; income (annual)
  u35       ;; debt-to-income-ratio
  u48       ;; employment-history (months)
  u2        ;; loan-history-count
  u0        ;; default-count
)
```

### 2. Submit Loan Application
```clarity
(contract-call? .loan-oracle submit-loan-application
  u1001     ;; loan-id
  u25000    ;; amount
  "home-renovation"  ;; purpose
  u36       ;; term-months
  u500      ;; requested-rate (5.00%)
)
```

### 3. Generate AI Prediction (Authorized Agents Only)
```clarity
(contract-call? .loan-oracle generate-ai-prediction
  u1001     ;; loan-id
  u85       ;; repayment-probability
  u92       ;; confidence-score
  (list "good-credit" "stable-income" "low-debt-ratio")  ;; prediction-factors
  "v2.1"    ;; model-version
)
```

### 4. Query Borrower Profile
```clarity
(contract-call? .loan-oracle get-borrower-profile 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### 5. Get AI Prediction Results
```clarity
(contract-call? .loan-oracle get-ai-prediction u1001)
```

## 🔐 Access Control

### Contract Owner Powers
- Add/remove authorized AI agents
- Update oracle fees (max 10%)
- Modify risk assessment weights
- System configuration changes

### Authorized Agents
- Generate AI predictions
- Update loan statuses
- Record loan performance data
- Access to prediction functions

### Public Functions
- Register borrower profiles
- Submit loan applications
- Query public data
- View oracle statistics

## 🧪 Testing

### Running Tests
```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/loan-oracle.test.ts

# Check contract syntax
clarinet check
```

### Test Coverage
- Borrower registration and profile updates
- Loan application submission and validation
- AI prediction generation and accuracy
- Risk assessment calculations
- Access control and authorization
- Error handling and edge cases

## 📈 Oracle Statistics

Track key metrics:
- Total loans processed
- Total predictions made
- Current oracle fee rate
- Model accuracy rates
- Risk distribution analysis

## 🛡️ Security Features

### Input Validation
- Credit score range validation (300-850)
- Loan amount limits ($1K - $1M)
- Term length restrictions (6-360 months)
- Debt-to-income ratio caps

### Access Controls
- Contract owner privileges
- Authorized agent system
- Function-level permissions
- Secure state management

### Error Handling
- Comprehensive error codes
- Graceful failure modes
- Input sanitization
- State consistency checks

## 🔄 Future Enhancements

- Multi-factor authentication for agents
- Machine learning model versioning
- Advanced risk analytics dashboard
- Integration with external credit bureaus
- Real-time market risk adjustments
- Automated loan approval workflows

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📞 Support

For questions and support:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation wiki

---

**Built with ❤️ using Clarity and Stacks blockchain**