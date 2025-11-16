from hyperliquid.info import Info
import json

info = Info()
market_data = info.all_mids()
zec_price = float(market_data["ZEC"])

print(f"Current ZEC Price: ${zec_price:.2f}")

# Load the latest levels from dashboard
try:
    with open('dashboard_status.json', 'r') as f:
        data = json.load(f)
    market = data['market_status']
    print(f"Support: ${market.get('support', 'Not set')}")
    print(f"Resistance: ${market.get('resistance', 'Not set')}")
    
    if market.get('support') and market.get('resistance'):
        if zec_price > market['resistance']:
            print("✅ PRICE ABOVE RESISTANCE - Should trigger LONG")
        elif zec_price < market['support']:
            print("✅ PRICE BELOW SUPPORT - Should trigger SHORT")
        else:
            print("❌ Price inside range - No trade signal")
    else:
        print("❌ Support/Resistance levels not calculated yet")
        
except Exception as e:
    print(f"Error loading levels: {e}")
