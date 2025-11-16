from hyperliquid.info import Info
from hyperliquid.exchange import Exchange
from hyperliquid.utils import constants
import time
import os

print("=== ZEC Live Trading Bot ===")
print("NOTE: Using TESTNET for safety")
print("Bot is running... Press Ctrl+C to stop")

# === CONFIGURATION === 
# TESTNET - Change to False for mainnet later
USE_TESTNET = True
BASE_URL = constants.TESTNET_API_URL if USE_TESTNET else constants.MAINNET_API_URL

# Your wallet address and private key
# FOR TESTNET - use a test wallet, not your real one!
WALLET_ADDRESS = "YOUR_WALLET_ADDRESS_HERE"  # REPLACE THIS
PRIVATE_KEY = "YOUR_PRIVATE_KEY_HERE"       # REPLACE THIS

# Trading parameters
SYMBOL = "ZEC"
SIZE = 0.01  # Start with 0.01 ZEC for testing

# === INITIALIZE ===
info = Info(BASE_URL, skip_ws=True)
exchange = Exchange(BASE_URL, WALLET_ADDRESS, PRIVATE_KEY)

# Trading state
active_trade = None
price_history = []
last_candle_time = None
trade_cooldown = 0

def calculate_support_resistance(prices):
    """Calculate dynamic support and resistance from recent price action"""
    if len(prices) < 20:
        return None, None
    
    recent = prices[-20:]
    resistance = max(recent) + 0.5
    support = min(recent) - 0.5
    
    return support, resistance

def place_order(side, entry_price):
    """Place a market order with stop loss and take profit"""
    try:
        print(f"📤 Placing {side} order for {SIZE} ZEC...")
        
        # Place main order
        order_result = exchange.market_open(SYMBOL, side == "buy", SIZE, None, None)
        print(f"✅ Order placed: {order_result}")
        
        # Calculate stop loss and take profit
        if side == "buy":
            stop_price = entry_price - 1.0
            take_profit_price = entry_price + 1.5
        else:  # sell
            stop_price = entry_price + 1.0
            take_profit_price = entry_price - 1.5
        
        print(f"   Entry: ${entry_price:.2f}, SL: ${stop_price:.2f}, TP: ${take_profit_price:.2f}")
        
        return True
        
    except Exception as e:
        print(f"❌ Order failed: {e}")
        return False

def close_position():
    """Close the current position"""
    try:
        print("📤 Closing position...")
        close_result = exchange.market_close(SYMBOL)
        print(f"✅ Position closed: {close_result}")
        return True
    except Exception as e:
        print(f"❌ Close failed: {e}")
        return False

# === MAIN LOOP ===
while True:
    try:
        # Get current ZEC price
        market_data = info.all_mids()
        zec_price = float(market_data["ZEC"])
        
        # Add to price history
        price_history.append(zec_price)
        if len(price_history) > 100:
            price_history.pop(0)
        
        # Calculate dynamic levels
        support, resistance = calculate_support_resistance(price_history)
        
        # Get current minute
        current_time = int(time.time())
        current_minute = current_time // 60
        
        # Show status
        if support and resistance:
            status = f"Price: ${zec_price:.2f} | Res: ${resistance:.2f} | Sup: ${support:.2f}"
        else:
            status = f"Price: ${zec_price:.2f} | Gathering data..."
        
        # Decrease cooldown
        if trade_cooldown > 0:
            trade_cooldown -= 1
        
        # Check for new candle
        if last_candle_time != current_minute:
            if last_candle_time is not None and support and resistance:
                print(f"🎯 Candle Closed at ${zec_price:.2f}")
                
                # ENTRY LOGIC
                if not active_trade and trade_cooldown == 0:
                    if zec_price > resistance:
                        if place_order("buy", zec_price):
                            active_trade = {"type": "LONG", "entry": zec_price}
                            print(">>> 🟢 LIVE LONG POSITION OPENED!")
                            
                    elif zec_price < support:
                        if place_order("sell", zec_price):
                            active_trade = {"type": "SHORT", "entry": zec_price}  
                            print(">>> 🔴 LIVE SHORT POSITION OPENED!")
                    else:
                        print("   Price inside range - no trade")
            
            last_candle_time = current_minute
        
        # SIMPLE EXIT LOGIC (for now - we'll add proper SL/TP later)
        if active_trade:
            if active_trade['type'] == 'LONG' and zec_price <= active_trade['entry'] - 1.0:
                if close_position():
                    pnl = zec_price - active_trade['entry']
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
            elif active_trade['type'] == 'SHORT' and zec_price >= active_trade['entry'] + 1.0:
                if close_position():
                    pnl = active_trade['entry'] - zec_price
                    print(f">>> ❌ STOP LOSS HIT! Loss: ${pnl:.2f}")
                    active_trade = None
                    trade_cooldown = 3
        
        # Show cooldown status
        if trade_cooldown > 0:
            status += f" | Cooldown: {trade_cooldown}m"
        
        print(status)
        time.sleep(5)
        
    except Exception as e:
        print(f"Error: {e}")
        time.sleep(10)
