from hyperliquid.info import Info
import json

info = Info()
market_data = info.all_mids()
current_price = float(market_data["ZEC"])

print(f"Current Price: ${current_price:.2f}")

try:
    with open('dashboard_status.json', 'r') as f:
        data = json.load(f)
    
    market = data['market_status']
    
    print("\n🎯 1-MINUTE STRATEGY:")
    if market.get('1min_support') and market.get('1min_resistance'):
        support_1min = market['1min_support']
        resistance_1min = market['1min_resistance']
        print(f"Support: ${support_1min:.2f}")
        print(f"Resistance: ${resistance_1min:.2f}")
        print(f"Price vs Range: ${current_price:.2f}")
        
        if current_price > resistance_1min:
            print("✅ SHOULD TRADE: Price ABOVE resistance")
        elif current_price < support_1min:
            print("✅ SHOULD TRADE: Price BELOW support")  
        else:
            print("❌ NO TRADE: Price inside range")
    
    print("\n🎯🎯 15-MINUTE STRATEGY:")
    if market.get('15min_support') and market.get('15min_resistance'):
        support_15min = market['15min_support']
        resistance_15min = market['15min_resistance']
        print(f"Support: ${support_15min:.2f}")
        print(f"Resistance: ${resistance_15min:.2f}")
        print(f"Price vs Range: ${current_price:.2f}")
        
        if current_price > resistance_15min:
            print("✅ SHOULD TRADE: Price ABOVE resistance")
        elif current_price < support_15min:
            print("✅ SHOULD TRADE: Price BELOW support")
        else:
            print("❌ NO TRADE: Price inside range")

except Exception as e:
    print(f"Error: {e}")
