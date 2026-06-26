import { i as __toCommonJS, n as __esmMin, r as __exportAll, t as __commonJSMin } from "./chunk-D1ys62Yj.js";
//#region node_modules/ms/index.js
var require_ms = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	/**
	* Helpers.
	*/
	var s = 1e3;
	var m = s * 60;
	var h = m * 60;
	var d = h * 24;
	var w = d * 7;
	var y = d * 365.25;
	/**
	* Parse or format the given `val`.
	*
	* Options:
	*
	*  - `long` verbose formatting [false]
	*
	* @param {String|Number} val
	* @param {Object} [options]
	* @throws {Error} throw an error if val is not a non-empty string or a number
	* @return {String|Number}
	* @api public
	*/
	module.exports = function(val, options) {
		options = options || {};
		var type = typeof val;
		if (type === "string" && val.length > 0) return parse(val);
		else if (type === "number" && isFinite(val)) return options.long ? fmtLong(val) : fmtShort(val);
		throw new Error("val is not a non-empty string or a valid number. val=" + JSON.stringify(val));
	};
	/**
	* Parse the given `str` and return milliseconds.
	*
	* @param {String} str
	* @return {Number}
	* @api private
	*/
	function parse(str) {
		str = String(str);
		if (str.length > 100) return;
		var match = /^(-?(?:\d+)?\.?\d+) *(milliseconds?|msecs?|ms|seconds?|secs?|s|minutes?|mins?|m|hours?|hrs?|h|days?|d|weeks?|w|years?|yrs?|y)?$/i.exec(str);
		if (!match) return;
		var n = parseFloat(match[1]);
		switch ((match[2] || "ms").toLowerCase()) {
			case "years":
			case "year":
			case "yrs":
			case "yr":
			case "y": return n * y;
			case "weeks":
			case "week":
			case "w": return n * w;
			case "days":
			case "day":
			case "d": return n * d;
			case "hours":
			case "hour":
			case "hrs":
			case "hr":
			case "h": return n * h;
			case "minutes":
			case "minute":
			case "mins":
			case "min":
			case "m": return n * m;
			case "seconds":
			case "second":
			case "secs":
			case "sec":
			case "s": return n * s;
			case "milliseconds":
			case "millisecond":
			case "msecs":
			case "msec":
			case "ms": return n;
			default: return;
		}
	}
	/**
	* Short format for `ms`.
	*
	* @param {Number} ms
	* @return {String}
	* @api private
	*/
	function fmtShort(ms) {
		var msAbs = Math.abs(ms);
		if (msAbs >= d) return Math.round(ms / d) + "d";
		if (msAbs >= h) return Math.round(ms / h) + "h";
		if (msAbs >= m) return Math.round(ms / m) + "m";
		if (msAbs >= s) return Math.round(ms / s) + "s";
		return ms + "ms";
	}
	/**
	* Long format for `ms`.
	*
	* @param {Number} ms
	* @return {String}
	* @api private
	*/
	function fmtLong(ms) {
		var msAbs = Math.abs(ms);
		if (msAbs >= d) return plural(ms, msAbs, d, "day");
		if (msAbs >= h) return plural(ms, msAbs, h, "hour");
		if (msAbs >= m) return plural(ms, msAbs, m, "minute");
		if (msAbs >= s) return plural(ms, msAbs, s, "second");
		return ms + " ms";
	}
	/**
	* Pluralization helper.
	*/
	function plural(ms, msAbs, n, name) {
		var isPlural = msAbs >= n * 1.5;
		return Math.round(ms / n) + " " + name + (isPlural ? "s" : "");
	}
}));
//#endregion
//#region node_modules/debug/src/common.js
var require_common = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	/**
	* This is the common logic for both the Node.js and web browser
	* implementations of `debug()`.
	*/
	function setup(env) {
		createDebug.debug = createDebug;
		createDebug.default = createDebug;
		createDebug.coerce = coerce;
		createDebug.disable = disable;
		createDebug.enable = enable;
		createDebug.enabled = enabled;
		createDebug.humanize = require_ms();
		createDebug.destroy = destroy;
		Object.keys(env).forEach((key) => {
			createDebug[key] = env[key];
		});
		/**
		* The currently active debug mode names, and names to skip.
		*/
		createDebug.names = [];
		createDebug.skips = [];
		/**
		* Map of special "%n" handling functions, for the debug "format" argument.
		*
		* Valid key names are a single, lower or upper-case letter, i.e. "n" and "N".
		*/
		createDebug.formatters = {};
		/**
		* Selects a color for a debug namespace
		* @param {String} namespace The namespace string for the debug instance to be colored
		* @return {Number|String} An ANSI color code for the given namespace
		* @api private
		*/
		function selectColor(namespace) {
			let hash = 0;
			for (let i = 0; i < namespace.length; i++) {
				hash = (hash << 5) - hash + namespace.charCodeAt(i);
				hash |= 0;
			}
			return createDebug.colors[Math.abs(hash) % createDebug.colors.length];
		}
		createDebug.selectColor = selectColor;
		/**
		* Create a debugger with the given `namespace`.
		*
		* @param {String} namespace
		* @return {Function}
		* @api public
		*/
		function createDebug(namespace) {
			let prevTime;
			let enableOverride = null;
			let namespacesCache;
			let enabledCache;
			function debug(...args) {
				if (!debug.enabled) return;
				const self = debug;
				const curr = Number(/* @__PURE__ */ new Date());
				self.diff = curr - (prevTime || curr);
				self.prev = prevTime;
				self.curr = curr;
				prevTime = curr;
				args[0] = createDebug.coerce(args[0]);
				if (typeof args[0] !== "string") args.unshift("%O");
				let index = 0;
				args[0] = args[0].replace(/%([a-zA-Z%])/g, (match, format) => {
					if (match === "%%") return "%";
					index++;
					const formatter = createDebug.formatters[format];
					if (typeof formatter === "function") {
						const val = args[index];
						match = formatter.call(self, val);
						args.splice(index, 1);
						index--;
					}
					return match;
				});
				createDebug.formatArgs.call(self, args);
				(self.log || createDebug.log).apply(self, args);
			}
			debug.namespace = namespace;
			debug.useColors = createDebug.useColors();
			debug.color = createDebug.selectColor(namespace);
			debug.extend = extend;
			debug.destroy = createDebug.destroy;
			Object.defineProperty(debug, "enabled", {
				enumerable: true,
				configurable: false,
				get: () => {
					if (enableOverride !== null) return enableOverride;
					if (namespacesCache !== createDebug.namespaces) {
						namespacesCache = createDebug.namespaces;
						enabledCache = createDebug.enabled(namespace);
					}
					return enabledCache;
				},
				set: (v) => {
					enableOverride = v;
				}
			});
			if (typeof createDebug.init === "function") createDebug.init(debug);
			return debug;
		}
		function extend(namespace, delimiter) {
			const newDebug = createDebug(this.namespace + (typeof delimiter === "undefined" ? ":" : delimiter) + namespace);
			newDebug.log = this.log;
			return newDebug;
		}
		/**
		* Enables a debug mode by namespaces. This can include modes
		* separated by a colon and wildcards.
		*
		* @param {String} namespaces
		* @api public
		*/
		function enable(namespaces) {
			createDebug.save(namespaces);
			createDebug.namespaces = namespaces;
			createDebug.names = [];
			createDebug.skips = [];
			const split = (typeof namespaces === "string" ? namespaces : "").trim().replace(/\s+/g, ",").split(",").filter(Boolean);
			for (const ns of split) if (ns[0] === "-") createDebug.skips.push(ns.slice(1));
			else createDebug.names.push(ns);
		}
		/**
		* Checks if the given string matches a namespace template, honoring
		* asterisks as wildcards.
		*
		* @param {String} search
		* @param {String} template
		* @return {Boolean}
		*/
		function matchesTemplate(search, template) {
			let searchIndex = 0;
			let templateIndex = 0;
			let starIndex = -1;
			let matchIndex = 0;
			while (searchIndex < search.length) if (templateIndex < template.length && (template[templateIndex] === search[searchIndex] || template[templateIndex] === "*")) if (template[templateIndex] === "*") {
				starIndex = templateIndex;
				matchIndex = searchIndex;
				templateIndex++;
			} else {
				searchIndex++;
				templateIndex++;
			}
			else if (starIndex !== -1) {
				templateIndex = starIndex + 1;
				matchIndex++;
				searchIndex = matchIndex;
			} else return false;
			while (templateIndex < template.length && template[templateIndex] === "*") templateIndex++;
			return templateIndex === template.length;
		}
		/**
		* Disable debug output.
		*
		* @return {String} namespaces
		* @api public
		*/
		function disable() {
			const namespaces = [...createDebug.names, ...createDebug.skips.map((namespace) => "-" + namespace)].join(",");
			createDebug.enable("");
			return namespaces;
		}
		/**
		* Returns true if the given mode name is enabled, false otherwise.
		*
		* @param {String} name
		* @return {Boolean}
		* @api public
		*/
		function enabled(name) {
			for (const skip of createDebug.skips) if (matchesTemplate(name, skip)) return false;
			for (const ns of createDebug.names) if (matchesTemplate(name, ns)) return true;
			return false;
		}
		/**
		* Coerce `val`.
		*
		* @param {Mixed} val
		* @return {Mixed}
		* @api private
		*/
		function coerce(val) {
			if (val instanceof Error) return val.stack || val.message;
			return val;
		}
		/**
		* XXX DO NOT USE. This is a temporary stub function.
		* XXX It WILL be removed in the next major release.
		*/
		function destroy() {
			console.warn("Instance method `debug.destroy()` is deprecated and no longer does anything. It will be removed in the next major version of `debug`.");
		}
		createDebug.enable(createDebug.load());
		return createDebug;
	}
	module.exports = setup;
}));
//#endregion
//#region node_modules/debug/src/browser.js
var require_browser$3 = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	/**
	* This is the web browser implementation of `debug()`.
	*/
	exports.formatArgs = formatArgs;
	exports.save = save;
	exports.load = load;
	exports.useColors = useColors;
	exports.storage = localstorage();
	exports.destroy = (() => {
		let warned = false;
		return () => {
			if (!warned) {
				warned = true;
				console.warn("Instance method `debug.destroy()` is deprecated and no longer does anything. It will be removed in the next major version of `debug`.");
			}
		};
	})();
	/**
	* Colors.
	*/
	exports.colors = [
		"#0000CC",
		"#0000FF",
		"#0033CC",
		"#0033FF",
		"#0066CC",
		"#0066FF",
		"#0099CC",
		"#0099FF",
		"#00CC00",
		"#00CC33",
		"#00CC66",
		"#00CC99",
		"#00CCCC",
		"#00CCFF",
		"#3300CC",
		"#3300FF",
		"#3333CC",
		"#3333FF",
		"#3366CC",
		"#3366FF",
		"#3399CC",
		"#3399FF",
		"#33CC00",
		"#33CC33",
		"#33CC66",
		"#33CC99",
		"#33CCCC",
		"#33CCFF",
		"#6600CC",
		"#6600FF",
		"#6633CC",
		"#6633FF",
		"#66CC00",
		"#66CC33",
		"#9900CC",
		"#9900FF",
		"#9933CC",
		"#9933FF",
		"#99CC00",
		"#99CC33",
		"#CC0000",
		"#CC0033",
		"#CC0066",
		"#CC0099",
		"#CC00CC",
		"#CC00FF",
		"#CC3300",
		"#CC3333",
		"#CC3366",
		"#CC3399",
		"#CC33CC",
		"#CC33FF",
		"#CC6600",
		"#CC6633",
		"#CC9900",
		"#CC9933",
		"#CCCC00",
		"#CCCC33",
		"#FF0000",
		"#FF0033",
		"#FF0066",
		"#FF0099",
		"#FF00CC",
		"#FF00FF",
		"#FF3300",
		"#FF3333",
		"#FF3366",
		"#FF3399",
		"#FF33CC",
		"#FF33FF",
		"#FF6600",
		"#FF6633",
		"#FF9900",
		"#FF9933",
		"#FFCC00",
		"#FFCC33"
	];
	/**
	* Currently only WebKit-based Web Inspectors, Firefox >= v31,
	* and the Firebug extension (any Firefox version) are known
	* to support "%c" CSS customizations.
	*
	* TODO: add a `localStorage` variable to explicitly enable/disable colors
	*/
	function useColors() {
		if (typeof window !== "undefined" && window.process && (window.process.type === "renderer" || window.process.__nwjs)) return true;
		if (typeof navigator !== "undefined" && navigator.userAgent && navigator.userAgent.toLowerCase().match(/(edge|trident)\/(\d+)/)) return false;
		let m;
		return typeof document !== "undefined" && document.documentElement && document.documentElement.style && document.documentElement.style.WebkitAppearance || typeof window !== "undefined" && window.console && (window.console.firebug || window.console.exception && window.console.table) || typeof navigator !== "undefined" && navigator.userAgent && (m = navigator.userAgent.toLowerCase().match(/firefox\/(\d+)/)) && parseInt(m[1], 10) >= 31 || typeof navigator !== "undefined" && navigator.userAgent && navigator.userAgent.toLowerCase().match(/applewebkit\/(\d+)/);
	}
	/**
	* Colorize log arguments if enabled.
	*
	* @api public
	*/
	function formatArgs(args) {
		args[0] = (this.useColors ? "%c" : "") + this.namespace + (this.useColors ? " %c" : " ") + args[0] + (this.useColors ? "%c " : " ") + "+" + module.exports.humanize(this.diff);
		if (!this.useColors) return;
		const c = "color: " + this.color;
		args.splice(1, 0, c, "color: inherit");
		let index = 0;
		let lastC = 0;
		args[0].replace(/%[a-zA-Z%]/g, (match) => {
			if (match === "%%") return;
			index++;
			if (match === "%c") lastC = index;
		});
		args.splice(lastC, 0, c);
	}
	/**
	* Invokes `console.debug()` when available.
	* No-op when `console.debug` is not a "function".
	* If `console.debug` is not available, falls back
	* to `console.log`.
	*
	* @api public
	*/
	exports.log = console.debug || console.log || (() => {});
	/**
	* Save `namespaces`.
	*
	* @param {String} namespaces
	* @api private
	*/
	function save(namespaces) {
		try {
			if (namespaces) exports.storage.setItem("debug", namespaces);
			else exports.storage.removeItem("debug");
		} catch (error) {}
	}
	/**
	* Load `namespaces`.
	*
	* @return {String} returns the previously persisted debug modes
	* @api private
	*/
	function load() {
		let r;
		try {
			r = exports.storage.getItem("debug") || exports.storage.getItem("DEBUG");
		} catch (error) {}
		if (!r && typeof process !== "undefined" && "env" in process) r = process.env.DEBUG;
		return r;
	}
	/**
	* Localstorage attempts to return the localstorage.
	*
	* This is necessary because safari throws
	* when a user disables cookies/localstorage
	* and you attempt to access it.
	*
	* @return {LocalStorage}
	* @api private
	*/
	function localstorage() {
		try {
			return localStorage;
		} catch (error) {}
	}
	module.exports = require_common()(exports);
	var { formatters } = module.exports;
	/**
	* Map %j to `JSON.stringify()`, since no Web Inspectors do that by default.
	*/
	formatters.j = function(v) {
		try {
			return JSON.stringify(v);
		} catch (error) {
			return "[UnexpectedJSONParseError]: " + error.message;
		}
	};
}));
//#endregion
//#region node_modules/peek-readable/lib/EndOfFileStream.js
var require_EndOfFileStream = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.EndOfStreamError = exports.defaultMessages = void 0;
	exports.defaultMessages = "End-Of-Stream";
	/**
	* Thrown on read operation of the end of file or stream has been reached
	*/
	var EndOfStreamError = class extends Error {
		constructor() {
			super(exports.defaultMessages);
		}
	};
	exports.EndOfStreamError = EndOfStreamError;
}));
//#endregion
//#region node_modules/peek-readable/lib/Deferred.js
var require_Deferred = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.Deferred = void 0;
	var Deferred = class {
		constructor() {
			this.resolve = () => null;
			this.reject = () => null;
			this.promise = new Promise((resolve, reject) => {
				this.reject = reject;
				this.resolve = resolve;
			});
		}
	};
	exports.Deferred = Deferred;
}));
//#endregion
//#region node_modules/peek-readable/lib/StreamReader.js
var require_StreamReader = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.StreamReader = exports.EndOfStreamError = void 0;
	var EndOfFileStream_1 = require_EndOfFileStream();
	var Deferred_1 = require_Deferred();
	var EndOfFileStream_2 = require_EndOfFileStream();
	Object.defineProperty(exports, "EndOfStreamError", {
		enumerable: true,
		get: function() {
			return EndOfFileStream_2.EndOfStreamError;
		}
	});
	var maxStreamReadSize = 1 * 1024 * 1024;
	var StreamReader = class {
		constructor(s) {
			this.s = s;
			/**
			* Deferred used for postponed read request (as not data is yet available to read)
			*/
			this.deferred = null;
			this.endOfStream = false;
			/**
			* Store peeked data
			* @type {Array}
			*/
			this.peekQueue = [];
			if (!s.read || !s.once) throw new Error("Expected an instance of stream.Readable");
			this.s.once("end", () => this.reject(new EndOfFileStream_1.EndOfStreamError()));
			this.s.once("error", (err) => this.reject(err));
			this.s.once("close", () => this.reject(/* @__PURE__ */ new Error("Stream closed")));
		}
		/**
		* Read ahead (peek) from stream. Subsequent read or peeks will return the same data
		* @param uint8Array - Uint8Array (or Buffer) to store data read from stream in
		* @param offset - Offset target
		* @param length - Number of bytes to read
		* @returns Number of bytes peeked
		*/
		async peek(uint8Array, offset, length) {
			const bytesRead = await this.read(uint8Array, offset, length);
			this.peekQueue.push(uint8Array.subarray(offset, offset + bytesRead));
			return bytesRead;
		}
		/**
		* Read chunk from stream
		* @param buffer - Target Uint8Array (or Buffer) to store data read from stream in
		* @param offset - Offset target
		* @param length - Number of bytes to read
		* @returns Number of bytes read
		*/
		async read(buffer, offset, length) {
			if (length === 0) return 0;
			if (this.peekQueue.length === 0 && this.endOfStream) throw new EndOfFileStream_1.EndOfStreamError();
			let remaining = length;
			let bytesRead = 0;
			while (this.peekQueue.length > 0 && remaining > 0) {
				const peekData = this.peekQueue.pop();
				if (!peekData) throw new Error("peekData should be defined");
				const lenCopy = Math.min(peekData.length, remaining);
				buffer.set(peekData.subarray(0, lenCopy), offset + bytesRead);
				bytesRead += lenCopy;
				remaining -= lenCopy;
				if (lenCopy < peekData.length) this.peekQueue.push(peekData.subarray(lenCopy));
			}
			while (remaining > 0 && !this.endOfStream) {
				const reqLen = Math.min(remaining, maxStreamReadSize);
				const chunkLen = await this.readFromStream(buffer, offset + bytesRead, reqLen);
				bytesRead += chunkLen;
				if (chunkLen < reqLen) break;
				remaining -= chunkLen;
			}
			return bytesRead;
		}
		/**
		* Read chunk from stream
		* @param buffer Target Uint8Array (or Buffer) to store data read from stream in
		* @param offset Offset target
		* @param length Number of bytes to read
		* @returns Number of bytes read
		*/
		async readFromStream(buffer, offset, length) {
			const readBuffer = this.s.read(length);
			if (readBuffer) {
				buffer.set(readBuffer, offset);
				return readBuffer.length;
			} else {
				const request = {
					buffer,
					offset,
					length,
					deferred: new Deferred_1.Deferred()
				};
				this.deferred = request.deferred;
				this.s.once("readable", () => {
					this.readDeferred(request);
				});
				return request.deferred.promise;
			}
		}
		/**
		* Process deferred read request
		* @param request Deferred read request
		*/
		readDeferred(request) {
			const readBuffer = this.s.read(request.length);
			if (readBuffer) {
				request.buffer.set(readBuffer, request.offset);
				request.deferred.resolve(readBuffer.length);
				this.deferred = null;
			} else this.s.once("readable", () => {
				this.readDeferred(request);
			});
		}
		reject(err) {
			this.endOfStream = true;
			if (this.deferred) {
				this.deferred.reject(err);
				this.deferred = null;
			}
		}
	};
	exports.StreamReader = StreamReader;
}));
//#endregion
//#region node_modules/peek-readable/lib/index.js
var require_lib$3 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.StreamReader = exports.EndOfStreamError = void 0;
	var EndOfFileStream_1 = require_EndOfFileStream();
	Object.defineProperty(exports, "EndOfStreamError", {
		enumerable: true,
		get: function() {
			return EndOfFileStream_1.EndOfStreamError;
		}
	});
	var StreamReader_1 = require_StreamReader();
	Object.defineProperty(exports, "StreamReader", {
		enumerable: true,
		get: function() {
			return StreamReader_1.StreamReader;
		}
	});
}));
//#endregion
//#region node_modules/strtok3/lib/AbstractTokenizer.js
var require_AbstractTokenizer = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AbstractTokenizer = void 0;
	var peek_readable_1 = require_lib$3();
	/**
	* Core tokenizer
	*/
	var AbstractTokenizer = class {
		constructor(fileInfo) {
			/**
			* Tokenizer-stream position
			*/
			this.position = 0;
			this.numBuffer = new Uint8Array(8);
			this.fileInfo = fileInfo ? fileInfo : {};
		}
		/**
		* Read a token from the tokenizer-stream
		* @param token - The token to read
		* @param position - If provided, the desired position in the tokenizer-stream
		* @returns Promise with token data
		*/
		async readToken(token, position = this.position) {
			const uint8Array = Buffer.alloc(token.len);
			if (await this.readBuffer(uint8Array, { position }) < token.len) throw new peek_readable_1.EndOfStreamError();
			return token.get(uint8Array, 0);
		}
		/**
		* Peek a token from the tokenizer-stream.
		* @param token - Token to peek from the tokenizer-stream.
		* @param position - Offset where to begin reading within the file. If position is null, data will be read from the current file position.
		* @returns Promise with token data
		*/
		async peekToken(token, position = this.position) {
			const uint8Array = Buffer.alloc(token.len);
			if (await this.peekBuffer(uint8Array, { position }) < token.len) throw new peek_readable_1.EndOfStreamError();
			return token.get(uint8Array, 0);
		}
		/**
		* Read a numeric token from the stream
		* @param token - Numeric token
		* @returns Promise with number
		*/
		async readNumber(token) {
			if (await this.readBuffer(this.numBuffer, { length: token.len }) < token.len) throw new peek_readable_1.EndOfStreamError();
			return token.get(this.numBuffer, 0);
		}
		/**
		* Read a numeric token from the stream
		* @param token - Numeric token
		* @returns Promise with number
		*/
		async peekNumber(token) {
			if (await this.peekBuffer(this.numBuffer, { length: token.len }) < token.len) throw new peek_readable_1.EndOfStreamError();
			return token.get(this.numBuffer, 0);
		}
		/**
		* Ignore number of bytes, advances the pointer in under tokenizer-stream.
		* @param length - Number of bytes to ignore
		* @return resolves the number of bytes ignored, equals length if this available, otherwise the number of bytes available
		*/
		async ignore(length) {
			if (this.fileInfo.size !== void 0) {
				const bytesLeft = this.fileInfo.size - this.position;
				if (length > bytesLeft) {
					this.position += bytesLeft;
					return bytesLeft;
				}
			}
			this.position += length;
			return length;
		}
		async close() {}
		normalizeOptions(uint8Array, options) {
			if (options && options.position !== void 0 && options.position < this.position) throw new Error("`options.position` must be equal or greater than `tokenizer.position`");
			if (options) return {
				mayBeLess: options.mayBeLess === true,
				offset: options.offset ? options.offset : 0,
				length: options.length ? options.length : uint8Array.length - (options.offset ? options.offset : 0),
				position: options.position ? options.position : this.position
			};
			return {
				mayBeLess: false,
				offset: 0,
				length: uint8Array.length,
				position: this.position
			};
		}
	};
	exports.AbstractTokenizer = AbstractTokenizer;
}));
//#endregion
//#region node_modules/strtok3/lib/ReadStreamTokenizer.js
var require_ReadStreamTokenizer = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ReadStreamTokenizer = void 0;
	var AbstractTokenizer_1 = require_AbstractTokenizer();
	var peek_readable_1 = require_lib$3();
	var maxBufferSize = 256e3;
	var ReadStreamTokenizer = class extends AbstractTokenizer_1.AbstractTokenizer {
		constructor(stream, fileInfo) {
			super(fileInfo);
			this.streamReader = new peek_readable_1.StreamReader(stream);
		}
		/**
		* Get file information, an HTTP-client may implement this doing a HEAD request
		* @return Promise with file information
		*/
		async getFileInfo() {
			return this.fileInfo;
		}
		/**
		* Read buffer from tokenizer
		* @param uint8Array - Target Uint8Array to fill with data read from the tokenizer-stream
		* @param options - Read behaviour options
		* @returns Promise with number of bytes read
		*/
		async readBuffer(uint8Array, options) {
			const normOptions = this.normalizeOptions(uint8Array, options);
			const skipBytes = normOptions.position - this.position;
			if (skipBytes > 0) {
				await this.ignore(skipBytes);
				return this.readBuffer(uint8Array, options);
			} else if (skipBytes < 0) throw new Error("`options.position` must be equal or greater than `tokenizer.position`");
			if (normOptions.length === 0) return 0;
			const bytesRead = await this.streamReader.read(uint8Array, normOptions.offset, normOptions.length);
			this.position += bytesRead;
			if ((!options || !options.mayBeLess) && bytesRead < normOptions.length) throw new peek_readable_1.EndOfStreamError();
			return bytesRead;
		}
		/**
		* Peek (read ahead) buffer from tokenizer
		* @param uint8Array - Uint8Array (or Buffer) to write data to
		* @param options - Read behaviour options
		* @returns Promise with number of bytes peeked
		*/
		async peekBuffer(uint8Array, options) {
			const normOptions = this.normalizeOptions(uint8Array, options);
			let bytesRead = 0;
			if (normOptions.position) {
				const skipBytes = normOptions.position - this.position;
				if (skipBytes > 0) {
					const skipBuffer = new Uint8Array(normOptions.length + skipBytes);
					bytesRead = await this.peekBuffer(skipBuffer, { mayBeLess: normOptions.mayBeLess });
					uint8Array.set(skipBuffer.subarray(skipBytes), normOptions.offset);
					return bytesRead - skipBytes;
				} else if (skipBytes < 0) throw new Error("Cannot peek from a negative offset in a stream");
			}
			if (normOptions.length > 0) {
				try {
					bytesRead = await this.streamReader.peek(uint8Array, normOptions.offset, normOptions.length);
				} catch (err) {
					if (options && options.mayBeLess && err instanceof peek_readable_1.EndOfStreamError) return 0;
					throw err;
				}
				if (!normOptions.mayBeLess && bytesRead < normOptions.length) throw new peek_readable_1.EndOfStreamError();
			}
			return bytesRead;
		}
		async ignore(length) {
			const bufSize = Math.min(maxBufferSize, length);
			const buf = new Uint8Array(bufSize);
			let totBytesRead = 0;
			while (totBytesRead < length) {
				const remaining = length - totBytesRead;
				const bytesRead = await this.readBuffer(buf, { length: Math.min(bufSize, remaining) });
				if (bytesRead < 0) return bytesRead;
				totBytesRead += bytesRead;
			}
			return totBytesRead;
		}
	};
	exports.ReadStreamTokenizer = ReadStreamTokenizer;
}));
//#endregion
//#region node_modules/strtok3/lib/BufferTokenizer.js
var require_BufferTokenizer = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.BufferTokenizer = void 0;
	var peek_readable_1 = require_lib$3();
	var AbstractTokenizer_1 = require_AbstractTokenizer();
	var BufferTokenizer = class extends AbstractTokenizer_1.AbstractTokenizer {
		/**
		* Construct BufferTokenizer
		* @param uint8Array - Uint8Array to tokenize
		* @param fileInfo - Pass additional file information to the tokenizer
		*/
		constructor(uint8Array, fileInfo) {
			super(fileInfo);
			this.uint8Array = uint8Array;
			this.fileInfo.size = this.fileInfo.size ? this.fileInfo.size : uint8Array.length;
		}
		/**
		* Read buffer from tokenizer
		* @param uint8Array - Uint8Array to tokenize
		* @param options - Read behaviour options
		* @returns {Promise<number>}
		*/
		async readBuffer(uint8Array, options) {
			if (options && options.position) {
				if (options.position < this.position) throw new Error("`options.position` must be equal or greater than `tokenizer.position`");
				this.position = options.position;
			}
			const bytesRead = await this.peekBuffer(uint8Array, options);
			this.position += bytesRead;
			return bytesRead;
		}
		/**
		* Peek (read ahead) buffer from tokenizer
		* @param uint8Array
		* @param options - Read behaviour options
		* @returns {Promise<number>}
		*/
		async peekBuffer(uint8Array, options) {
			const normOptions = this.normalizeOptions(uint8Array, options);
			const bytes2read = Math.min(this.uint8Array.length - normOptions.position, normOptions.length);
			if (!normOptions.mayBeLess && bytes2read < normOptions.length) throw new peek_readable_1.EndOfStreamError();
			else {
				uint8Array.set(this.uint8Array.subarray(normOptions.position, normOptions.position + bytes2read), normOptions.offset);
				return bytes2read;
			}
		}
		async close() {}
	};
	exports.BufferTokenizer = BufferTokenizer;
}));
//#endregion
//#region node_modules/strtok3/lib/core.js
var require_core$2 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.fromBuffer = exports.fromStream = exports.EndOfStreamError = void 0;
	var ReadStreamTokenizer_1 = require_ReadStreamTokenizer();
	var BufferTokenizer_1 = require_BufferTokenizer();
	var peek_readable_1 = require_lib$3();
	Object.defineProperty(exports, "EndOfStreamError", {
		enumerable: true,
		get: function() {
			return peek_readable_1.EndOfStreamError;
		}
	});
	/**
	* Construct ReadStreamTokenizer from given Stream.
	* Will set fileSize, if provided given Stream has set the .path property/
	* @param stream - Read from Node.js Stream.Readable
	* @param fileInfo - Pass the file information, like size and MIME-type of the corresponding stream.
	* @returns ReadStreamTokenizer
	*/
	function fromStream(stream, fileInfo) {
		fileInfo = fileInfo ? fileInfo : {};
		return new ReadStreamTokenizer_1.ReadStreamTokenizer(stream, fileInfo);
	}
	exports.fromStream = fromStream;
	/**
	* Construct ReadStreamTokenizer from given Buffer.
	* @param uint8Array - Uint8Array to tokenize
	* @param fileInfo - Pass additional file information to the tokenizer
	* @returns BufferTokenizer
	*/
	function fromBuffer(uint8Array, fileInfo) {
		return new BufferTokenizer_1.BufferTokenizer(uint8Array, fileInfo);
	}
	exports.fromBuffer = fromBuffer;
}));
//#endregion
//#region node_modules/ieee754/index.js
var require_ieee754 = /* @__PURE__ */ __commonJSMin(((exports) => {
	/*! ieee754. BSD-3-Clause License. Feross Aboukhadijeh <https://feross.org/opensource> */
	exports.read = function(buffer, offset, isLE, mLen, nBytes) {
		var e, m;
		var eLen = nBytes * 8 - mLen - 1;
		var eMax = (1 << eLen) - 1;
		var eBias = eMax >> 1;
		var nBits = -7;
		var i = isLE ? nBytes - 1 : 0;
		var d = isLE ? -1 : 1;
		var s = buffer[offset + i];
		i += d;
		e = s & (1 << -nBits) - 1;
		s >>= -nBits;
		nBits += eLen;
		for (; nBits > 0; e = e * 256 + buffer[offset + i], i += d, nBits -= 8);
		m = e & (1 << -nBits) - 1;
		e >>= -nBits;
		nBits += mLen;
		for (; nBits > 0; m = m * 256 + buffer[offset + i], i += d, nBits -= 8);
		if (e === 0) e = 1 - eBias;
		else if (e === eMax) return m ? NaN : (s ? -1 : 1) * Infinity;
		else {
			m = m + Math.pow(2, mLen);
			e = e - eBias;
		}
		return (s ? -1 : 1) * m * Math.pow(2, e - mLen);
	};
	exports.write = function(buffer, value, offset, isLE, mLen, nBytes) {
		var e, m, c;
		var eLen = nBytes * 8 - mLen - 1;
		var eMax = (1 << eLen) - 1;
		var eBias = eMax >> 1;
		var rt = mLen === 23 ? Math.pow(2, -24) - Math.pow(2, -77) : 0;
		var i = isLE ? 0 : nBytes - 1;
		var d = isLE ? 1 : -1;
		var s = value < 0 || value === 0 && 1 / value < 0 ? 1 : 0;
		value = Math.abs(value);
		if (isNaN(value) || value === Infinity) {
			m = isNaN(value) ? 1 : 0;
			e = eMax;
		} else {
			e = Math.floor(Math.log(value) / Math.LN2);
			if (value * (c = Math.pow(2, -e)) < 1) {
				e--;
				c *= 2;
			}
			if (e + eBias >= 1) value += rt / c;
			else value += rt * Math.pow(2, 1 - eBias);
			if (value * c >= 2) {
				e++;
				c /= 2;
			}
			if (e + eBias >= eMax) {
				m = 0;
				e = eMax;
			} else if (e + eBias >= 1) {
				m = (value * c - 1) * Math.pow(2, mLen);
				e = e + eBias;
			} else {
				m = value * Math.pow(2, eBias - 1) * Math.pow(2, mLen);
				e = 0;
			}
		}
		for (; mLen >= 8; buffer[offset + i] = m & 255, i += d, m /= 256, mLen -= 8);
		e = e << mLen | m;
		eLen += mLen;
		for (; eLen > 0; buffer[offset + i] = e & 255, i += d, e /= 256, eLen -= 8);
		buffer[offset + i - d] |= s * 128;
	};
}));
//#endregion
//#region node_modules/token-types/lib/index.js
var require_lib$2 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AnsiStringType = exports.StringType = exports.BufferType = exports.Uint8ArrayType = exports.IgnoreType = exports.Float80_LE = exports.Float80_BE = exports.Float64_LE = exports.Float64_BE = exports.Float32_LE = exports.Float32_BE = exports.Float16_LE = exports.Float16_BE = exports.INT64_BE = exports.UINT64_BE = exports.INT64_LE = exports.UINT64_LE = exports.INT32_LE = exports.INT32_BE = exports.INT24_BE = exports.INT24_LE = exports.INT16_LE = exports.INT16_BE = exports.INT8 = exports.UINT32_BE = exports.UINT32_LE = exports.UINT24_BE = exports.UINT24_LE = exports.UINT16_BE = exports.UINT16_LE = exports.UINT8 = void 0;
	var ieee754 = require_ieee754();
	function dv(array) {
		return new DataView(array.buffer, array.byteOffset);
	}
	/**
	* 8-bit unsigned integer
	*/
	exports.UINT8 = {
		len: 1,
		get(array, offset) {
			return dv(array).getUint8(offset);
		},
		put(array, offset, value) {
			dv(array).setUint8(offset, value);
			return offset + 1;
		}
	};
	/**
	* 16-bit unsigned integer, Little Endian byte order
	*/
	exports.UINT16_LE = {
		len: 2,
		get(array, offset) {
			return dv(array).getUint16(offset, true);
		},
		put(array, offset, value) {
			dv(array).setUint16(offset, value, true);
			return offset + 2;
		}
	};
	/**
	* 16-bit unsigned integer, Big Endian byte order
	*/
	exports.UINT16_BE = {
		len: 2,
		get(array, offset) {
			return dv(array).getUint16(offset);
		},
		put(array, offset, value) {
			dv(array).setUint16(offset, value);
			return offset + 2;
		}
	};
	/**
	* 24-bit unsigned integer, Little Endian byte order
	*/
	exports.UINT24_LE = {
		len: 3,
		get(array, offset) {
			const dataView = dv(array);
			return dataView.getUint8(offset) + (dataView.getUint16(offset + 1, true) << 8);
		},
		put(array, offset, value) {
			const dataView = dv(array);
			dataView.setUint8(offset, value & 255);
			dataView.setUint16(offset + 1, value >> 8, true);
			return offset + 3;
		}
	};
	/**
	* 24-bit unsigned integer, Big Endian byte order
	*/
	exports.UINT24_BE = {
		len: 3,
		get(array, offset) {
			const dataView = dv(array);
			return (dataView.getUint16(offset) << 8) + dataView.getUint8(offset + 2);
		},
		put(array, offset, value) {
			const dataView = dv(array);
			dataView.setUint16(offset, value >> 8);
			dataView.setUint8(offset + 2, value & 255);
			return offset + 3;
		}
	};
	/**
	* 32-bit unsigned integer, Little Endian byte order
	*/
	exports.UINT32_LE = {
		len: 4,
		get(array, offset) {
			return dv(array).getUint32(offset, true);
		},
		put(array, offset, value) {
			dv(array).setUint32(offset, value, true);
			return offset + 4;
		}
	};
	/**
	* 32-bit unsigned integer, Big Endian byte order
	*/
	exports.UINT32_BE = {
		len: 4,
		get(array, offset) {
			return dv(array).getUint32(offset);
		},
		put(array, offset, value) {
			dv(array).setUint32(offset, value);
			return offset + 4;
		}
	};
	/**
	* 8-bit signed integer
	*/
	exports.INT8 = {
		len: 1,
		get(array, offset) {
			return dv(array).getInt8(offset);
		},
		put(array, offset, value) {
			dv(array).setInt8(offset, value);
			return offset + 1;
		}
	};
	/**
	* 16-bit signed integer, Big Endian byte order
	*/
	exports.INT16_BE = {
		len: 2,
		get(array, offset) {
			return dv(array).getInt16(offset);
		},
		put(array, offset, value) {
			dv(array).setInt16(offset, value);
			return offset + 2;
		}
	};
	/**
	* 16-bit signed integer, Little Endian byte order
	*/
	exports.INT16_LE = {
		len: 2,
		get(array, offset) {
			return dv(array).getInt16(offset, true);
		},
		put(array, offset, value) {
			dv(array).setInt16(offset, value, true);
			return offset + 2;
		}
	};
	/**
	* 24-bit signed integer, Little Endian byte order
	*/
	exports.INT24_LE = {
		len: 3,
		get(array, offset) {
			const unsigned = exports.UINT24_LE.get(array, offset);
			return unsigned > 8388607 ? unsigned - 16777216 : unsigned;
		},
		put(array, offset, value) {
			const dataView = dv(array);
			dataView.setUint8(offset, value & 255);
			dataView.setUint16(offset + 1, value >> 8, true);
			return offset + 3;
		}
	};
	/**
	* 24-bit signed integer, Big Endian byte order
	*/
	exports.INT24_BE = {
		len: 3,
		get(array, offset) {
			const unsigned = exports.UINT24_BE.get(array, offset);
			return unsigned > 8388607 ? unsigned - 16777216 : unsigned;
		},
		put(array, offset, value) {
			const dataView = dv(array);
			dataView.setUint16(offset, value >> 8);
			dataView.setUint8(offset + 2, value & 255);
			return offset + 3;
		}
	};
	/**
	* 32-bit signed integer, Big Endian byte order
	*/
	exports.INT32_BE = {
		len: 4,
		get(array, offset) {
			return dv(array).getInt32(offset);
		},
		put(array, offset, value) {
			dv(array).setInt32(offset, value);
			return offset + 4;
		}
	};
	/**
	* 32-bit signed integer, Big Endian byte order
	*/
	exports.INT32_LE = {
		len: 4,
		get(array, offset) {
			return dv(array).getInt32(offset, true);
		},
		put(array, offset, value) {
			dv(array).setInt32(offset, value, true);
			return offset + 4;
		}
	};
	/**
	* 64-bit unsigned integer, Little Endian byte order
	*/
	exports.UINT64_LE = {
		len: 8,
		get(array, offset) {
			return dv(array).getBigUint64(offset, true);
		},
		put(array, offset, value) {
			dv(array).setBigUint64(offset, value, true);
			return offset + 8;
		}
	};
	/**
	* 64-bit signed integer, Little Endian byte order
	*/
	exports.INT64_LE = {
		len: 8,
		get(array, offset) {
			return dv(array).getBigInt64(offset, true);
		},
		put(array, offset, value) {
			dv(array).setBigInt64(offset, value, true);
			return offset + 8;
		}
	};
	/**
	* 64-bit unsigned integer, Big Endian byte order
	*/
	exports.UINT64_BE = {
		len: 8,
		get(array, offset) {
			return dv(array).getBigUint64(offset);
		},
		put(array, offset, value) {
			dv(array).setBigUint64(offset, value);
			return offset + 8;
		}
	};
	/**
	* 64-bit signed integer, Big Endian byte order
	*/
	exports.INT64_BE = {
		len: 8,
		get(array, offset) {
			return dv(array).getBigInt64(offset);
		},
		put(array, offset, value) {
			dv(array).setBigInt64(offset, value);
			return offset + 8;
		}
	};
	/**
	* IEEE 754 16-bit (half precision) float, big endian
	*/
	exports.Float16_BE = {
		len: 2,
		get(dataView, offset) {
			return ieee754.read(dataView, offset, false, 10, this.len);
		},
		put(dataView, offset, value) {
			ieee754.write(dataView, value, offset, false, 10, this.len);
			return offset + this.len;
		}
	};
	/**
	* IEEE 754 16-bit (half precision) float, little endian
	*/
	exports.Float16_LE = {
		len: 2,
		get(array, offset) {
			return ieee754.read(array, offset, true, 10, this.len);
		},
		put(array, offset, value) {
			ieee754.write(array, value, offset, true, 10, this.len);
			return offset + this.len;
		}
	};
	/**
	* IEEE 754 32-bit (single precision) float, big endian
	*/
	exports.Float32_BE = {
		len: 4,
		get(array, offset) {
			return dv(array).getFloat32(offset);
		},
		put(array, offset, value) {
			dv(array).setFloat32(offset, value);
			return offset + 4;
		}
	};
	/**
	* IEEE 754 32-bit (single precision) float, little endian
	*/
	exports.Float32_LE = {
		len: 4,
		get(array, offset) {
			return dv(array).getFloat32(offset, true);
		},
		put(array, offset, value) {
			dv(array).setFloat32(offset, value, true);
			return offset + 4;
		}
	};
	/**
	* IEEE 754 64-bit (double precision) float, big endian
	*/
	exports.Float64_BE = {
		len: 8,
		get(array, offset) {
			return dv(array).getFloat64(offset);
		},
		put(array, offset, value) {
			dv(array).setFloat64(offset, value);
			return offset + 8;
		}
	};
	/**
	* IEEE 754 64-bit (double precision) float, little endian
	*/
	exports.Float64_LE = {
		len: 8,
		get(array, offset) {
			return dv(array).getFloat64(offset, true);
		},
		put(array, offset, value) {
			dv(array).setFloat64(offset, value, true);
			return offset + 8;
		}
	};
	/**
	* IEEE 754 80-bit (extended precision) float, big endian
	*/
	exports.Float80_BE = {
		len: 10,
		get(array, offset) {
			return ieee754.read(array, offset, false, 63, this.len);
		},
		put(array, offset, value) {
			ieee754.write(array, value, offset, false, 63, this.len);
			return offset + this.len;
		}
	};
	/**
	* IEEE 754 80-bit (extended precision) float, little endian
	*/
	exports.Float80_LE = {
		len: 10,
		get(array, offset) {
			return ieee754.read(array, offset, true, 63, this.len);
		},
		put(array, offset, value) {
			ieee754.write(array, value, offset, true, 63, this.len);
			return offset + this.len;
		}
	};
	/**
	* Ignore a given number of bytes
	*/
	var IgnoreType = class {
		/**
		* @param len number of bytes to ignore
		*/
		constructor(len) {
			this.len = len;
		}
		get(array, off) {}
	};
	exports.IgnoreType = IgnoreType;
	var Uint8ArrayType = class {
		constructor(len) {
			this.len = len;
		}
		get(array, offset) {
			return array.subarray(offset, offset + this.len);
		}
	};
	exports.Uint8ArrayType = Uint8ArrayType;
	var BufferType = class {
		constructor(len) {
			this.len = len;
		}
		get(uint8Array, off) {
			return Buffer.from(uint8Array.subarray(off, off + this.len));
		}
	};
	exports.BufferType = BufferType;
	/**
	* Consume a fixed number of bytes from the stream and return a string with a specified encoding.
	*/
	var StringType = class {
		constructor(len, encoding) {
			this.len = len;
			this.encoding = encoding;
		}
		get(uint8Array, offset) {
			return Buffer.from(uint8Array).toString(this.encoding, offset, offset + this.len);
		}
	};
	exports.StringType = StringType;
	/**
	* ANSI Latin 1 String
	* Using windows-1252 / ISO 8859-1 decoding
	*/
	var AnsiStringType = class AnsiStringType {
		constructor(len) {
			this.len = len;
		}
		static decode(buffer, offset, until) {
			let str = "";
			for (let i = offset; i < until; ++i) str += AnsiStringType.codePointToString(AnsiStringType.singleByteDecoder(buffer[i]));
			return str;
		}
		static inRange(a, min, max) {
			return min <= a && a <= max;
		}
		static codePointToString(cp) {
			if (cp <= 65535) return String.fromCharCode(cp);
			else {
				cp -= 65536;
				return String.fromCharCode((cp >> 10) + 55296, (cp & 1023) + 56320);
			}
		}
		static singleByteDecoder(bite) {
			if (AnsiStringType.inRange(bite, 0, 127)) return bite;
			const codePoint = AnsiStringType.windows1252[bite - 128];
			if (codePoint === null) throw Error("invaliding encoding");
			return codePoint;
		}
		get(buffer, offset = 0) {
			return AnsiStringType.decode(buffer, offset, offset + this.len);
		}
	};
	exports.AnsiStringType = AnsiStringType;
	AnsiStringType.windows1252 = [
		8364,
		129,
		8218,
		402,
		8222,
		8230,
		8224,
		8225,
		710,
		8240,
		352,
		8249,
		338,
		141,
		381,
		143,
		144,
		8216,
		8217,
		8220,
		8221,
		8226,
		8211,
		8212,
		732,
		8482,
		353,
		8250,
		339,
		157,
		382,
		376,
		160,
		161,
		162,
		163,
		164,
		165,
		166,
		167,
		168,
		169,
		170,
		171,
		172,
		173,
		174,
		175,
		176,
		177,
		178,
		179,
		180,
		181,
		182,
		183,
		184,
		185,
		186,
		187,
		188,
		189,
		190,
		191,
		192,
		193,
		194,
		195,
		196,
		197,
		198,
		199,
		200,
		201,
		202,
		203,
		204,
		205,
		206,
		207,
		208,
		209,
		210,
		211,
		212,
		213,
		214,
		215,
		216,
		217,
		218,
		219,
		220,
		221,
		222,
		223,
		224,
		225,
		226,
		227,
		228,
		229,
		230,
		231,
		232,
		233,
		234,
		235,
		236,
		237,
		238,
		239,
		240,
		241,
		242,
		243,
		244,
		245,
		246,
		247,
		248,
		249,
		250,
		251,
		252,
		253,
		254,
		255
	];
}));
//#endregion
//#region node_modules/file-type/util.js
var require_util$1 = /* @__PURE__ */ __commonJSMin(((exports) => {
	exports.stringToBytes = (string) => [...string].map((character) => character.charCodeAt(0));
	/**
	Checks whether the TAR checksum is valid.
	
	@param {Buffer} buffer - The TAR header `[offset ... offset + 512]`.
	@param {number} offset - TAR header offset.
	@returns {boolean} `true` if the TAR checksum is valid, otherwise `false`.
	*/
	exports.tarHeaderChecksumMatches = (buffer, offset = 0) => {
		const readSum = parseInt(buffer.toString("utf8", 148, 154).replace(/\0.*$/, "").trim(), 8);
		if (isNaN(readSum)) return false;
		let sum = 256;
		for (let i = offset; i < offset + 148; i++) sum += buffer[i];
		for (let i = offset + 156; i < offset + 512; i++) sum += buffer[i];
		return readSum === sum;
	};
	/**
	ID3 UINT32 sync-safe tokenizer token.
	28 bits (representing up to 256MB) integer, the msb is 0 to avoid "false syncsignals".
	*/
	exports.uint32SyncSafeToken = {
		get: (buffer, offset) => {
			return buffer[offset + 3] & 127 | buffer[offset + 2] << 7 | buffer[offset + 1] << 14 | buffer[offset] << 21;
		},
		len: 4
	};
}));
//#endregion
//#region node_modules/file-type/supported.js
var require_supported = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	module.exports = {
		extensions: [
			"jpg",
			"png",
			"apng",
			"gif",
			"webp",
			"flif",
			"xcf",
			"cr2",
			"cr3",
			"orf",
			"arw",
			"dng",
			"nef",
			"rw2",
			"raf",
			"tif",
			"bmp",
			"icns",
			"jxr",
			"psd",
			"indd",
			"zip",
			"tar",
			"rar",
			"gz",
			"bz2",
			"7z",
			"dmg",
			"mp4",
			"mid",
			"mkv",
			"webm",
			"mov",
			"avi",
			"mpg",
			"mp2",
			"mp3",
			"m4a",
			"oga",
			"ogg",
			"ogv",
			"opus",
			"flac",
			"wav",
			"spx",
			"amr",
			"pdf",
			"epub",
			"exe",
			"swf",
			"rtf",
			"wasm",
			"woff",
			"woff2",
			"eot",
			"ttf",
			"otf",
			"ico",
			"flv",
			"ps",
			"xz",
			"sqlite",
			"nes",
			"crx",
			"xpi",
			"cab",
			"deb",
			"ar",
			"rpm",
			"Z",
			"lz",
			"cfb",
			"mxf",
			"mts",
			"blend",
			"bpg",
			"docx",
			"pptx",
			"xlsx",
			"3gp",
			"3g2",
			"jp2",
			"jpm",
			"jpx",
			"mj2",
			"aif",
			"qcp",
			"odt",
			"ods",
			"odp",
			"xml",
			"mobi",
			"heic",
			"cur",
			"ktx",
			"ape",
			"wv",
			"dcm",
			"ics",
			"glb",
			"pcap",
			"dsf",
			"lnk",
			"alias",
			"voc",
			"ac3",
			"m4v",
			"m4p",
			"m4b",
			"f4v",
			"f4p",
			"f4b",
			"f4a",
			"mie",
			"asf",
			"ogm",
			"ogx",
			"mpc",
			"arrow",
			"shp",
			"aac",
			"mp1",
			"it",
			"s3m",
			"xm",
			"ai",
			"skp",
			"avif",
			"eps",
			"lzh",
			"pgp",
			"asar",
			"stl",
			"chm",
			"3mf",
			"zst",
			"jxl",
			"vcf"
		],
		mimeTypes: [
			"image/jpeg",
			"image/png",
			"image/gif",
			"image/webp",
			"image/flif",
			"image/x-xcf",
			"image/x-canon-cr2",
			"image/x-canon-cr3",
			"image/tiff",
			"image/bmp",
			"image/vnd.ms-photo",
			"image/vnd.adobe.photoshop",
			"application/x-indesign",
			"application/epub+zip",
			"application/x-xpinstall",
			"application/vnd.oasis.opendocument.text",
			"application/vnd.oasis.opendocument.spreadsheet",
			"application/vnd.oasis.opendocument.presentation",
			"application/vnd.openxmlformats-officedocument.wordprocessingml.document",
			"application/vnd.openxmlformats-officedocument.presentationml.presentation",
			"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
			"application/zip",
			"application/x-tar",
			"application/x-rar-compressed",
			"application/gzip",
			"application/x-bzip2",
			"application/x-7z-compressed",
			"application/x-apple-diskimage",
			"application/x-apache-arrow",
			"video/mp4",
			"audio/midi",
			"video/x-matroska",
			"video/webm",
			"video/quicktime",
			"video/vnd.avi",
			"audio/vnd.wave",
			"audio/qcelp",
			"audio/x-ms-asf",
			"video/x-ms-asf",
			"application/vnd.ms-asf",
			"video/mpeg",
			"video/3gpp",
			"audio/mpeg",
			"audio/mp4",
			"audio/opus",
			"video/ogg",
			"audio/ogg",
			"application/ogg",
			"audio/x-flac",
			"audio/ape",
			"audio/wavpack",
			"audio/amr",
			"application/pdf",
			"application/x-msdownload",
			"application/x-shockwave-flash",
			"application/rtf",
			"application/wasm",
			"font/woff",
			"font/woff2",
			"application/vnd.ms-fontobject",
			"font/ttf",
			"font/otf",
			"image/x-icon",
			"video/x-flv",
			"application/postscript",
			"application/eps",
			"application/x-xz",
			"application/x-sqlite3",
			"application/x-nintendo-nes-rom",
			"application/x-google-chrome-extension",
			"application/vnd.ms-cab-compressed",
			"application/x-deb",
			"application/x-unix-archive",
			"application/x-rpm",
			"application/x-compress",
			"application/x-lzip",
			"application/x-cfb",
			"application/x-mie",
			"application/mxf",
			"video/mp2t",
			"application/x-blender",
			"image/bpg",
			"image/jp2",
			"image/jpx",
			"image/jpm",
			"image/mj2",
			"audio/aiff",
			"application/xml",
			"application/x-mobipocket-ebook",
			"image/heif",
			"image/heif-sequence",
			"image/heic",
			"image/heic-sequence",
			"image/icns",
			"image/ktx",
			"application/dicom",
			"audio/x-musepack",
			"text/calendar",
			"text/vcard",
			"model/gltf-binary",
			"application/vnd.tcpdump.pcap",
			"audio/x-dsf",
			"application/x.ms.shortcut",
			"application/x.apple.alias",
			"audio/x-voc",
			"audio/vnd.dolby.dd-raw",
			"audio/x-m4a",
			"image/apng",
			"image/x-olympus-orf",
			"image/x-sony-arw",
			"image/x-adobe-dng",
			"image/x-nikon-nef",
			"image/x-panasonic-rw2",
			"image/x-fujifilm-raf",
			"video/x-m4v",
			"video/3gpp2",
			"application/x-esri-shape",
			"audio/aac",
			"audio/x-it",
			"audio/x-s3m",
			"audio/x-xm",
			"video/MP1S",
			"video/MP2P",
			"application/vnd.sketchup.skp",
			"image/avif",
			"application/x-lzh-compressed",
			"application/pgp-encrypted",
			"application/x-asar",
			"model/stl",
			"application/vnd.ms-htmlhelp",
			"model/3mf",
			"image/jxl",
			"application/zstd"
		]
	};
}));
//#endregion
//#region node_modules/file-type/core.js
var require_core$1 = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var Token = require_lib$2();
	var strtok3 = require_core$2();
	var { stringToBytes, tarHeaderChecksumMatches, uint32SyncSafeToken } = require_util$1();
	var supported = require_supported();
	var minimumBytes = 4100;
	async function fromStream(stream) {
		const tokenizer = await strtok3.fromStream(stream);
		try {
			return await fromTokenizer(tokenizer);
		} finally {
			await tokenizer.close();
		}
	}
	async function fromBuffer(input) {
		if (!(input instanceof Uint8Array || input instanceof ArrayBuffer || Buffer.isBuffer(input))) throw new TypeError(`Expected the \`input\` argument to be of type \`Uint8Array\` or \`Buffer\` or \`ArrayBuffer\`, got \`${typeof input}\``);
		const buffer = input instanceof Buffer ? input : Buffer.from(input);
		if (!(buffer && buffer.length > 1)) return;
		return fromTokenizer(strtok3.fromBuffer(buffer));
	}
	function _check(buffer, headers, options) {
		options = {
			offset: 0,
			...options
		};
		for (const [index, header] of headers.entries()) if (options.mask) {
			if (header !== (options.mask[index] & buffer[index + options.offset])) return false;
		} else if (header !== buffer[index + options.offset]) return false;
		return true;
	}
	async function fromTokenizer(tokenizer) {
		try {
			return _fromTokenizer(tokenizer);
		} catch (error) {
			if (!(error instanceof strtok3.EndOfStreamError)) throw error;
		}
	}
	async function _fromTokenizer(tokenizer) {
		let buffer = Buffer.alloc(minimumBytes);
		const bytesRead = 12;
		const check = (header, options) => _check(buffer, header, options);
		const checkString = (header, options) => check(stringToBytes(header), options);
		if (!tokenizer.fileInfo.size) tokenizer.fileInfo.size = Number.MAX_SAFE_INTEGER;
		await tokenizer.peekBuffer(buffer, {
			length: bytesRead,
			mayBeLess: true
		});
		if (check([66, 77])) return {
			ext: "bmp",
			mime: "image/bmp"
		};
		if (check([11, 119])) return {
			ext: "ac3",
			mime: "audio/vnd.dolby.dd-raw"
		};
		if (check([120, 1])) return {
			ext: "dmg",
			mime: "application/x-apple-diskimage"
		};
		if (check([77, 90])) return {
			ext: "exe",
			mime: "application/x-msdownload"
		};
		if (check([37, 33])) {
			await tokenizer.peekBuffer(buffer, {
				length: 24,
				mayBeLess: true
			});
			if (checkString("PS-Adobe-", { offset: 2 }) && checkString(" EPSF-", { offset: 14 })) return {
				ext: "eps",
				mime: "application/eps"
			};
			return {
				ext: "ps",
				mime: "application/postscript"
			};
		}
		if (check([31, 160]) || check([31, 157])) return {
			ext: "Z",
			mime: "application/x-compress"
		};
		if (check([
			255,
			216,
			255
		])) return {
			ext: "jpg",
			mime: "image/jpeg"
		};
		if (check([
			73,
			73,
			188
		])) return {
			ext: "jxr",
			mime: "image/vnd.ms-photo"
		};
		if (check([
			31,
			139,
			8
		])) return {
			ext: "gz",
			mime: "application/gzip"
		};
		if (check([
			66,
			90,
			104
		])) return {
			ext: "bz2",
			mime: "application/x-bzip2"
		};
		if (checkString("ID3")) {
			await tokenizer.ignore(6);
			const id3HeaderLen = await tokenizer.readToken(uint32SyncSafeToken);
			if (tokenizer.position + id3HeaderLen > tokenizer.fileInfo.size) return {
				ext: "mp3",
				mime: "audio/mpeg"
			};
			await tokenizer.ignore(id3HeaderLen);
			return fromTokenizer(tokenizer);
		}
		if (checkString("MP+")) return {
			ext: "mpc",
			mime: "audio/x-musepack"
		};
		if ((buffer[0] === 67 || buffer[0] === 70) && check([87, 83], { offset: 1 })) return {
			ext: "swf",
			mime: "application/x-shockwave-flash"
		};
		if (check([
			71,
			73,
			70
		])) return {
			ext: "gif",
			mime: "image/gif"
		};
		if (checkString("FLIF")) return {
			ext: "flif",
			mime: "image/flif"
		};
		if (checkString("8BPS")) return {
			ext: "psd",
			mime: "image/vnd.adobe.photoshop"
		};
		if (checkString("WEBP", { offset: 8 })) return {
			ext: "webp",
			mime: "image/webp"
		};
		if (checkString("MPCK")) return {
			ext: "mpc",
			mime: "audio/x-musepack"
		};
		if (checkString("FORM")) return {
			ext: "aif",
			mime: "audio/aiff"
		};
		if (checkString("icns", { offset: 0 })) return {
			ext: "icns",
			mime: "image/icns"
		};
		if (check([
			80,
			75,
			3,
			4
		])) {
			try {
				while (tokenizer.position + 30 < tokenizer.fileInfo.size) {
					await tokenizer.readBuffer(buffer, { length: 30 });
					const zipHeader = {
						compressedSize: buffer.readUInt32LE(18),
						uncompressedSize: buffer.readUInt32LE(22),
						filenameLength: buffer.readUInt16LE(26),
						extraFieldLength: buffer.readUInt16LE(28)
					};
					zipHeader.filename = await tokenizer.readToken(new Token.StringType(zipHeader.filenameLength, "utf-8"));
					await tokenizer.ignore(zipHeader.extraFieldLength);
					if (zipHeader.filename === "META-INF/mozilla.rsa") return {
						ext: "xpi",
						mime: "application/x-xpinstall"
					};
					if (zipHeader.filename.endsWith(".rels") || zipHeader.filename.endsWith(".xml")) switch (zipHeader.filename.split("/")[0]) {
						case "_rels": break;
						case "word": return {
							ext: "docx",
							mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
						};
						case "ppt": return {
							ext: "pptx",
							mime: "application/vnd.openxmlformats-officedocument.presentationml.presentation"
						};
						case "xl": return {
							ext: "xlsx",
							mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
						};
						default: break;
					}
					if (zipHeader.filename.startsWith("xl/")) return {
						ext: "xlsx",
						mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
					};
					if (zipHeader.filename.startsWith("3D/") && zipHeader.filename.endsWith(".model")) return {
						ext: "3mf",
						mime: "model/3mf"
					};
					if (zipHeader.filename === "mimetype" && zipHeader.compressedSize === zipHeader.uncompressedSize) switch (await tokenizer.readToken(new Token.StringType(zipHeader.compressedSize, "utf-8"))) {
						case "application/epub+zip": return {
							ext: "epub",
							mime: "application/epub+zip"
						};
						case "application/vnd.oasis.opendocument.text": return {
							ext: "odt",
							mime: "application/vnd.oasis.opendocument.text"
						};
						case "application/vnd.oasis.opendocument.spreadsheet": return {
							ext: "ods",
							mime: "application/vnd.oasis.opendocument.spreadsheet"
						};
						case "application/vnd.oasis.opendocument.presentation": return {
							ext: "odp",
							mime: "application/vnd.oasis.opendocument.presentation"
						};
						default:
					}
					if (zipHeader.compressedSize === 0) {
						let nextHeaderIndex = -1;
						while (nextHeaderIndex < 0 && tokenizer.position < tokenizer.fileInfo.size) {
							await tokenizer.peekBuffer(buffer, { mayBeLess: true });
							nextHeaderIndex = buffer.indexOf("504B0304", 0, "hex");
							await tokenizer.ignore(nextHeaderIndex >= 0 ? nextHeaderIndex : buffer.length);
						}
					} else await tokenizer.ignore(zipHeader.compressedSize);
				}
			} catch (error) {
				if (!(error instanceof strtok3.EndOfStreamError)) throw error;
			}
			return {
				ext: "zip",
				mime: "application/zip"
			};
		}
		if (checkString("OggS")) {
			await tokenizer.ignore(28);
			const type = Buffer.alloc(8);
			await tokenizer.readBuffer(type);
			if (_check(type, [
				79,
				112,
				117,
				115,
				72,
				101,
				97,
				100
			])) return {
				ext: "opus",
				mime: "audio/opus"
			};
			if (_check(type, [
				128,
				116,
				104,
				101,
				111,
				114,
				97
			])) return {
				ext: "ogv",
				mime: "video/ogg"
			};
			if (_check(type, [
				1,
				118,
				105,
				100,
				101,
				111,
				0
			])) return {
				ext: "ogm",
				mime: "video/ogg"
			};
			if (_check(type, [
				127,
				70,
				76,
				65,
				67
			])) return {
				ext: "oga",
				mime: "audio/ogg"
			};
			if (_check(type, [
				83,
				112,
				101,
				101,
				120,
				32,
				32
			])) return {
				ext: "spx",
				mime: "audio/ogg"
			};
			if (_check(type, [
				1,
				118,
				111,
				114,
				98,
				105,
				115
			])) return {
				ext: "ogg",
				mime: "audio/ogg"
			};
			return {
				ext: "ogx",
				mime: "application/ogg"
			};
		}
		if (check([80, 75]) && (buffer[2] === 3 || buffer[2] === 5 || buffer[2] === 7) && (buffer[3] === 4 || buffer[3] === 6 || buffer[3] === 8)) return {
			ext: "zip",
			mime: "application/zip"
		};
		if (checkString("ftyp", { offset: 4 }) && (buffer[8] & 96) !== 0) {
			const brandMajor = buffer.toString("binary", 8, 12).replace("\0", " ").trim();
			switch (brandMajor) {
				case "avif": return {
					ext: "avif",
					mime: "image/avif"
				};
				case "mif1": return {
					ext: "heic",
					mime: "image/heif"
				};
				case "msf1": return {
					ext: "heic",
					mime: "image/heif-sequence"
				};
				case "heic":
				case "heix": return {
					ext: "heic",
					mime: "image/heic"
				};
				case "hevc":
				case "hevx": return {
					ext: "heic",
					mime: "image/heic-sequence"
				};
				case "qt": return {
					ext: "mov",
					mime: "video/quicktime"
				};
				case "M4V":
				case "M4VH":
				case "M4VP": return {
					ext: "m4v",
					mime: "video/x-m4v"
				};
				case "M4P": return {
					ext: "m4p",
					mime: "video/mp4"
				};
				case "M4B": return {
					ext: "m4b",
					mime: "audio/mp4"
				};
				case "M4A": return {
					ext: "m4a",
					mime: "audio/x-m4a"
				};
				case "F4V": return {
					ext: "f4v",
					mime: "video/mp4"
				};
				case "F4P": return {
					ext: "f4p",
					mime: "video/mp4"
				};
				case "F4A": return {
					ext: "f4a",
					mime: "audio/mp4"
				};
				case "F4B": return {
					ext: "f4b",
					mime: "audio/mp4"
				};
				case "crx": return {
					ext: "cr3",
					mime: "image/x-canon-cr3"
				};
				default:
					if (brandMajor.startsWith("3g")) {
						if (brandMajor.startsWith("3g2")) return {
							ext: "3g2",
							mime: "video/3gpp2"
						};
						return {
							ext: "3gp",
							mime: "video/3gpp"
						};
					}
					return {
						ext: "mp4",
						mime: "video/mp4"
					};
			}
		}
		if (checkString("MThd")) return {
			ext: "mid",
			mime: "audio/midi"
		};
		if (checkString("wOFF") && (check([
			0,
			1,
			0,
			0
		], { offset: 4 }) || checkString("OTTO", { offset: 4 }))) return {
			ext: "woff",
			mime: "font/woff"
		};
		if (checkString("wOF2") && (check([
			0,
			1,
			0,
			0
		], { offset: 4 }) || checkString("OTTO", { offset: 4 }))) return {
			ext: "woff2",
			mime: "font/woff2"
		};
		if (check([
			212,
			195,
			178,
			161
		]) || check([
			161,
			178,
			195,
			212
		])) return {
			ext: "pcap",
			mime: "application/vnd.tcpdump.pcap"
		};
		if (checkString("DSD ")) return {
			ext: "dsf",
			mime: "audio/x-dsf"
		};
		if (checkString("LZIP")) return {
			ext: "lz",
			mime: "application/x-lzip"
		};
		if (checkString("fLaC")) return {
			ext: "flac",
			mime: "audio/x-flac"
		};
		if (check([
			66,
			80,
			71,
			251
		])) return {
			ext: "bpg",
			mime: "image/bpg"
		};
		if (checkString("wvpk")) return {
			ext: "wv",
			mime: "audio/wavpack"
		};
		if (checkString("%PDF")) {
			await tokenizer.ignore(1350);
			const buffer = Buffer.alloc(Math.min(10 * 1024 * 1024, tokenizer.fileInfo.size));
			await tokenizer.readBuffer(buffer, { mayBeLess: true });
			if (buffer.includes(Buffer.from("AIPrivateData"))) return {
				ext: "ai",
				mime: "application/postscript"
			};
			return {
				ext: "pdf",
				mime: "application/pdf"
			};
		}
		if (check([
			0,
			97,
			115,
			109
		])) return {
			ext: "wasm",
			mime: "application/wasm"
		};
		if (check([
			73,
			73,
			42,
			0
		])) {
			if (checkString("CR", { offset: 8 })) return {
				ext: "cr2",
				mime: "image/x-canon-cr2"
			};
			if (check([
				28,
				0,
				254,
				0
			], { offset: 8 }) || check([
				31,
				0,
				11,
				0
			], { offset: 8 })) return {
				ext: "nef",
				mime: "image/x-nikon-nef"
			};
			if (check([
				8,
				0,
				0,
				0
			], { offset: 4 }) && (check([
				45,
				0,
				254,
				0
			], { offset: 8 }) || check([
				39,
				0,
				254,
				0
			], { offset: 8 }))) return {
				ext: "dng",
				mime: "image/x-adobe-dng"
			};
			buffer = Buffer.alloc(24);
			await tokenizer.peekBuffer(buffer);
			if ((check([
				16,
				251,
				134,
				1
			], { offset: 4 }) || check([
				8,
				0,
				0,
				0
			], { offset: 4 })) && check([
				0,
				254,
				0,
				4,
				0,
				1,
				0,
				0,
				0,
				1,
				0,
				0,
				0,
				3,
				1
			], { offset: 9 })) return {
				ext: "arw",
				mime: "image/x-sony-arw"
			};
			return {
				ext: "tif",
				mime: "image/tiff"
			};
		}
		if (check([
			77,
			77,
			0,
			42
		])) return {
			ext: "tif",
			mime: "image/tiff"
		};
		if (checkString("MAC ")) return {
			ext: "ape",
			mime: "audio/ape"
		};
		if (check([
			26,
			69,
			223,
			163
		])) {
			async function readField() {
				const msb = await tokenizer.peekNumber(Token.UINT8);
				let mask = 128;
				let ic = 0;
				while ((msb & mask) === 0 && mask !== 0) {
					++ic;
					mask >>= 1;
				}
				const id = Buffer.alloc(ic + 1);
				await tokenizer.readBuffer(id);
				return id;
			}
			async function readElement() {
				const id = await readField();
				const lenField = await readField();
				lenField[0] ^= 128 >> lenField.length - 1;
				const nrLen = Math.min(6, lenField.length);
				return {
					id: id.readUIntBE(0, id.length),
					len: lenField.readUIntBE(lenField.length - nrLen, nrLen)
				};
			}
			async function readChildren(level, children) {
				while (children > 0) {
					const e = await readElement();
					if (e.id === 17026) return tokenizer.readToken(new Token.StringType(e.len, "utf-8"));
					await tokenizer.ignore(e.len);
					--children;
				}
			}
			switch (await readChildren(1, (await readElement()).len)) {
				case "webm": return {
					ext: "webm",
					mime: "video/webm"
				};
				case "matroska": return {
					ext: "mkv",
					mime: "video/x-matroska"
				};
				default: return;
			}
		}
		if (check([
			82,
			73,
			70,
			70
		])) {
			if (check([
				65,
				86,
				73
			], { offset: 8 })) return {
				ext: "avi",
				mime: "video/vnd.avi"
			};
			if (check([
				87,
				65,
				86,
				69
			], { offset: 8 })) return {
				ext: "wav",
				mime: "audio/vnd.wave"
			};
			if (check([
				81,
				76,
				67,
				77
			], { offset: 8 })) return {
				ext: "qcp",
				mime: "audio/qcelp"
			};
		}
		if (checkString("SQLi")) return {
			ext: "sqlite",
			mime: "application/x-sqlite3"
		};
		if (check([
			78,
			69,
			83,
			26
		])) return {
			ext: "nes",
			mime: "application/x-nintendo-nes-rom"
		};
		if (checkString("Cr24")) return {
			ext: "crx",
			mime: "application/x-google-chrome-extension"
		};
		if (checkString("MSCF") || checkString("ISc(")) return {
			ext: "cab",
			mime: "application/vnd.ms-cab-compressed"
		};
		if (check([
			237,
			171,
			238,
			219
		])) return {
			ext: "rpm",
			mime: "application/x-rpm"
		};
		if (check([
			197,
			208,
			211,
			198
		])) return {
			ext: "eps",
			mime: "application/eps"
		};
		if (check([
			40,
			181,
			47,
			253
		])) return {
			ext: "zst",
			mime: "application/zstd"
		};
		if (check([
			79,
			84,
			84,
			79,
			0
		])) return {
			ext: "otf",
			mime: "font/otf"
		};
		if (checkString("#!AMR")) return {
			ext: "amr",
			mime: "audio/amr"
		};
		if (checkString("{\\rtf")) return {
			ext: "rtf",
			mime: "application/rtf"
		};
		if (check([
			70,
			76,
			86,
			1
		])) return {
			ext: "flv",
			mime: "video/x-flv"
		};
		if (checkString("IMPM")) return {
			ext: "it",
			mime: "audio/x-it"
		};
		if (checkString("-lh0-", { offset: 2 }) || checkString("-lh1-", { offset: 2 }) || checkString("-lh2-", { offset: 2 }) || checkString("-lh3-", { offset: 2 }) || checkString("-lh4-", { offset: 2 }) || checkString("-lh5-", { offset: 2 }) || checkString("-lh6-", { offset: 2 }) || checkString("-lh7-", { offset: 2 }) || checkString("-lzs-", { offset: 2 }) || checkString("-lz4-", { offset: 2 }) || checkString("-lz5-", { offset: 2 }) || checkString("-lhd-", { offset: 2 })) return {
			ext: "lzh",
			mime: "application/x-lzh-compressed"
		};
		if (check([
			0,
			0,
			1,
			186
		])) {
			if (check([33], {
				offset: 4,
				mask: [241]
			})) return {
				ext: "mpg",
				mime: "video/MP1S"
			};
			if (check([68], {
				offset: 4,
				mask: [196]
			})) return {
				ext: "mpg",
				mime: "video/MP2P"
			};
		}
		if (checkString("ITSF")) return {
			ext: "chm",
			mime: "application/vnd.ms-htmlhelp"
		};
		if (check([
			253,
			55,
			122,
			88,
			90,
			0
		])) return {
			ext: "xz",
			mime: "application/x-xz"
		};
		if (checkString("<?xml ")) return {
			ext: "xml",
			mime: "application/xml"
		};
		if (check([
			55,
			122,
			188,
			175,
			39,
			28
		])) return {
			ext: "7z",
			mime: "application/x-7z-compressed"
		};
		if (check([
			82,
			97,
			114,
			33,
			26,
			7
		]) && (buffer[6] === 0 || buffer[6] === 1)) return {
			ext: "rar",
			mime: "application/x-rar-compressed"
		};
		if (checkString("solid ")) return {
			ext: "stl",
			mime: "model/stl"
		};
		if (checkString("BLENDER")) return {
			ext: "blend",
			mime: "application/x-blender"
		};
		if (checkString("!<arch>")) {
			await tokenizer.ignore(8);
			if (await tokenizer.readToken(new Token.StringType(13, "ascii")) === "debian-binary") return {
				ext: "deb",
				mime: "application/x-deb"
			};
			return {
				ext: "ar",
				mime: "application/x-unix-archive"
			};
		}
		if (check([
			137,
			80,
			78,
			71,
			13,
			10,
			26,
			10
		])) {
			await tokenizer.ignore(8);
			async function readChunkHeader() {
				return {
					length: await tokenizer.readToken(Token.INT32_BE),
					type: await tokenizer.readToken(new Token.StringType(4, "binary"))
				};
			}
			do {
				const chunk = await readChunkHeader();
				if (chunk.length < 0) return;
				switch (chunk.type) {
					case "IDAT": return {
						ext: "png",
						mime: "image/png"
					};
					case "acTL": return {
						ext: "apng",
						mime: "image/apng"
					};
					default: await tokenizer.ignore(chunk.length + 4);
				}
			} while (tokenizer.position + 8 < tokenizer.fileInfo.size);
			return {
				ext: "png",
				mime: "image/png"
			};
		}
		if (check([
			65,
			82,
			82,
			79,
			87,
			49,
			0,
			0
		])) return {
			ext: "arrow",
			mime: "application/x-apache-arrow"
		};
		if (check([
			103,
			108,
			84,
			70,
			2,
			0,
			0,
			0
		])) return {
			ext: "glb",
			mime: "model/gltf-binary"
		};
		if (check([
			102,
			114,
			101,
			101
		], { offset: 4 }) || check([
			109,
			100,
			97,
			116
		], { offset: 4 }) || check([
			109,
			111,
			111,
			118
		], { offset: 4 }) || check([
			119,
			105,
			100,
			101
		], { offset: 4 })) return {
			ext: "mov",
			mime: "video/quicktime"
		};
		if (check([
			73,
			73,
			82,
			79,
			8,
			0,
			0,
			0,
			24
		])) return {
			ext: "orf",
			mime: "image/x-olympus-orf"
		};
		if (checkString("gimp xcf ")) return {
			ext: "xcf",
			mime: "image/x-xcf"
		};
		if (check([
			73,
			73,
			85,
			0,
			24,
			0,
			0,
			0,
			136,
			231,
			116,
			216
		])) return {
			ext: "rw2",
			mime: "image/x-panasonic-rw2"
		};
		if (check([
			48,
			38,
			178,
			117,
			142,
			102,
			207,
			17,
			166,
			217
		])) {
			async function readHeader() {
				const guid = Buffer.alloc(16);
				await tokenizer.readBuffer(guid);
				return {
					id: guid,
					size: Number(await tokenizer.readToken(Token.UINT64_LE))
				};
			}
			await tokenizer.ignore(30);
			while (tokenizer.position + 24 < tokenizer.fileInfo.size) {
				const header = await readHeader();
				let payload = header.size - 24;
				if (_check(header.id, [
					145,
					7,
					220,
					183,
					183,
					169,
					207,
					17,
					142,
					230,
					0,
					192,
					12,
					32,
					83,
					101
				])) {
					const typeId = Buffer.alloc(16);
					payload -= await tokenizer.readBuffer(typeId);
					if (_check(typeId, [
						64,
						158,
						105,
						248,
						77,
						91,
						207,
						17,
						168,
						253,
						0,
						128,
						95,
						92,
						68,
						43
					])) return {
						ext: "asf",
						mime: "audio/x-ms-asf"
					};
					if (_check(typeId, [
						192,
						239,
						25,
						188,
						77,
						91,
						207,
						17,
						168,
						253,
						0,
						128,
						95,
						92,
						68,
						43
					])) return {
						ext: "asf",
						mime: "video/x-ms-asf"
					};
					break;
				}
				await tokenizer.ignore(payload);
			}
			return {
				ext: "asf",
				mime: "application/vnd.ms-asf"
			};
		}
		if (check([
			171,
			75,
			84,
			88,
			32,
			49,
			49,
			187,
			13,
			10,
			26,
			10
		])) return {
			ext: "ktx",
			mime: "image/ktx"
		};
		if ((check([
			126,
			16,
			4
		]) || check([
			126,
			24,
			4
		])) && check([
			48,
			77,
			73,
			69
		], { offset: 4 })) return {
			ext: "mie",
			mime: "application/x-mie"
		};
		if (check([
			39,
			10,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0
		], { offset: 2 })) return {
			ext: "shp",
			mime: "application/x-esri-shape"
		};
		if (check([
			0,
			0,
			0,
			12,
			106,
			80,
			32,
			32,
			13,
			10,
			135,
			10
		])) {
			await tokenizer.ignore(20);
			switch (await tokenizer.readToken(new Token.StringType(4, "ascii"))) {
				case "jp2 ": return {
					ext: "jp2",
					mime: "image/jp2"
				};
				case "jpx ": return {
					ext: "jpx",
					mime: "image/jpx"
				};
				case "jpm ": return {
					ext: "jpm",
					mime: "image/jpm"
				};
				case "mjp2": return {
					ext: "mj2",
					mime: "image/mj2"
				};
				default: return;
			}
		}
		if (check([255, 10]) || check([
			0,
			0,
			0,
			12,
			74,
			88,
			76,
			32,
			13,
			10,
			135,
			10
		])) return {
			ext: "jxl",
			mime: "image/jxl"
		};
		if (check([
			0,
			0,
			1,
			186
		]) || check([
			0,
			0,
			1,
			179
		])) return {
			ext: "mpg",
			mime: "video/mpeg"
		};
		if (check([
			0,
			1,
			0,
			0,
			0
		])) return {
			ext: "ttf",
			mime: "font/ttf"
		};
		if (check([
			0,
			0,
			1,
			0
		])) return {
			ext: "ico",
			mime: "image/x-icon"
		};
		if (check([
			0,
			0,
			2,
			0
		])) return {
			ext: "cur",
			mime: "image/x-icon"
		};
		if (check([
			208,
			207,
			17,
			224,
			161,
			177,
			26,
			225
		])) return {
			ext: "cfb",
			mime: "application/x-cfb"
		};
		await tokenizer.peekBuffer(buffer, {
			length: Math.min(256, tokenizer.fileInfo.size),
			mayBeLess: true
		});
		if (checkString("BEGIN:")) {
			if (checkString("VCARD", { offset: 6 })) return {
				ext: "vcf",
				mime: "text/vcard"
			};
			if (checkString("VCALENDAR", { offset: 6 })) return {
				ext: "ics",
				mime: "text/calendar"
			};
		}
		if (checkString("FUJIFILMCCD-RAW")) return {
			ext: "raf",
			mime: "image/x-fujifilm-raf"
		};
		if (checkString("Extended Module:")) return {
			ext: "xm",
			mime: "audio/x-xm"
		};
		if (checkString("Creative Voice File")) return {
			ext: "voc",
			mime: "audio/x-voc"
		};
		if (check([
			4,
			0,
			0,
			0
		]) && buffer.length >= 16) {
			const jsonSize = buffer.readUInt32LE(12);
			if (jsonSize > 12 && buffer.length >= jsonSize + 16) try {
				const header = buffer.slice(16, jsonSize + 16).toString();
				if (JSON.parse(header).files) return {
					ext: "asar",
					mime: "application/x-asar"
				};
			} catch (_) {}
		}
		if (check([
			6,
			14,
			43,
			52,
			2,
			5,
			1,
			1,
			13,
			1,
			2,
			1,
			1,
			2
		])) return {
			ext: "mxf",
			mime: "application/mxf"
		};
		if (checkString("SCRM", { offset: 44 })) return {
			ext: "s3m",
			mime: "audio/x-s3m"
		};
		if (check([71], { offset: 4 }) && (check([71], { offset: 192 }) || check([71], { offset: 196 }))) return {
			ext: "mts",
			mime: "video/mp2t"
		};
		if (check([
			66,
			79,
			79,
			75,
			77,
			79,
			66,
			73
		], { offset: 60 })) return {
			ext: "mobi",
			mime: "application/x-mobipocket-ebook"
		};
		if (check([
			68,
			73,
			67,
			77
		], { offset: 128 })) return {
			ext: "dcm",
			mime: "application/dicom"
		};
		if (check([
			76,
			0,
			0,
			0,
			1,
			20,
			2,
			0,
			0,
			0,
			0,
			0,
			192,
			0,
			0,
			0,
			0,
			0,
			0,
			70
		])) return {
			ext: "lnk",
			mime: "application/x.ms.shortcut"
		};
		if (check([
			98,
			111,
			111,
			107,
			0,
			0,
			0,
			0,
			109,
			97,
			114,
			107,
			0,
			0,
			0,
			0
		])) return {
			ext: "alias",
			mime: "application/x.apple.alias"
		};
		if (check([76, 80], { offset: 34 }) && (check([
			0,
			0,
			1
		], { offset: 8 }) || check([
			1,
			0,
			2
		], { offset: 8 }) || check([
			2,
			0,
			2
		], { offset: 8 }))) return {
			ext: "eot",
			mime: "application/vnd.ms-fontobject"
		};
		if (check([
			6,
			6,
			237,
			245,
			216,
			29,
			70,
			229,
			189,
			49,
			239,
			231,
			254,
			116,
			183,
			29
		])) return {
			ext: "indd",
			mime: "application/x-indesign"
		};
		await tokenizer.peekBuffer(buffer, {
			length: Math.min(512, tokenizer.fileInfo.size),
			mayBeLess: true
		});
		if (tarHeaderChecksumMatches(buffer)) return {
			ext: "tar",
			mime: "application/x-tar"
		};
		if (check([
			255,
			254,
			255,
			14,
			83,
			0,
			107,
			0,
			101,
			0,
			116,
			0,
			99,
			0,
			104,
			0,
			85,
			0,
			112,
			0,
			32,
			0,
			77,
			0,
			111,
			0,
			100,
			0,
			101,
			0,
			108,
			0
		])) return {
			ext: "skp",
			mime: "application/vnd.sketchup.skp"
		};
		if (checkString("-----BEGIN PGP MESSAGE-----")) return {
			ext: "pgp",
			mime: "application/pgp-encrypted"
		};
		if (buffer.length >= 2 && check([255, 224], {
			offset: 0,
			mask: [255, 224]
		})) {
			if (check([16], {
				offset: 1,
				mask: [22]
			})) {
				if (check([8], {
					offset: 1,
					mask: [8]
				})) return {
					ext: "aac",
					mime: "audio/aac"
				};
				return {
					ext: "aac",
					mime: "audio/aac"
				};
			}
			if (check([2], {
				offset: 1,
				mask: [6]
			})) return {
				ext: "mp3",
				mime: "audio/mpeg"
			};
			if (check([4], {
				offset: 1,
				mask: [6]
			})) return {
				ext: "mp2",
				mime: "audio/mpeg"
			};
			if (check([6], {
				offset: 1,
				mask: [6]
			})) return {
				ext: "mp1",
				mime: "audio/mpeg"
			};
		}
	}
	var stream = (readableStream) => new Promise((resolve, reject) => {
		const stream = eval("require")("stream");
		readableStream.on("error", reject);
		readableStream.once("readable", async () => {
			const pass = new stream.PassThrough();
			let outputStream;
			if (stream.pipeline) outputStream = stream.pipeline(readableStream, pass, () => {});
			else outputStream = readableStream.pipe(pass);
			const chunk = readableStream.read(minimumBytes) || readableStream.read() || Buffer.alloc(0);
			try {
				pass.fileType = await fromBuffer(chunk);
			} catch (error) {
				reject(error);
			}
			resolve(outputStream);
		});
	});
	var fileType = {
		fromStream,
		fromTokenizer,
		fromBuffer,
		stream
	};
	Object.defineProperty(fileType, "extensions", { get() {
		return new Set(supported.extensions);
	} });
	Object.defineProperty(fileType, "mimeTypes", { get() {
		return new Set(supported.mimeTypes);
	} });
	module.exports = fileType;
}));
//#endregion
//#region node_modules/content-type/index.js
/*!
* content-type
* Copyright(c) 2015 Douglas Christopher Wilson
* MIT Licensed
*/
var require_content_type = /* @__PURE__ */ __commonJSMin(((exports) => {
	/**
	* RegExp to match *( ";" parameter ) in RFC 7231 sec 3.1.1.1
	*
	* parameter     = token "=" ( token / quoted-string )
	* token         = 1*tchar
	* tchar         = "!" / "#" / "$" / "%" / "&" / "'" / "*"
	*               / "+" / "-" / "." / "^" / "_" / "`" / "|" / "~"
	*               / DIGIT / ALPHA
	*               ; any VCHAR, except delimiters
	* quoted-string = DQUOTE *( qdtext / quoted-pair ) DQUOTE
	* qdtext        = HTAB / SP / %x21 / %x23-5B / %x5D-7E / obs-text
	* obs-text      = %x80-FF
	* quoted-pair   = "\" ( HTAB / SP / VCHAR / obs-text )
	*/
	var PARAM_REGEXP = /; *([!#$%&'*+.^_`|~0-9A-Za-z-]+) *= *("(?:[\u000b\u0020\u0021\u0023-\u005b\u005d-\u007e\u0080-\u00ff]|\\[\u000b\u0020-\u00ff])*"|[!#$%&'*+.^_`|~0-9A-Za-z-]+) */g;
	var TEXT_REGEXP = /^[\u000b\u0020-\u007e\u0080-\u00ff]+$/;
	var TOKEN_REGEXP = /^[!#$%&'*+.^_`|~0-9A-Za-z-]+$/;
	/**
	* RegExp to match quoted-pair in RFC 7230 sec 3.2.6
	*
	* quoted-pair = "\" ( HTAB / SP / VCHAR / obs-text )
	* obs-text    = %x80-FF
	*/
	var QESC_REGEXP = /\\([\u000b\u0020-\u00ff])/g;
	/**
	* RegExp to match chars that must be quoted-pair in RFC 7230 sec 3.2.6
	*/
	var QUOTE_REGEXP = /([\\"])/g;
	/**
	* RegExp to match type in RFC 7231 sec 3.1.1.1
	*
	* media-type = type "/" subtype
	* type       = token
	* subtype    = token
	*/
	var TYPE_REGEXP = /^[!#$%&'*+.^_`|~0-9A-Za-z-]+\/[!#$%&'*+.^_`|~0-9A-Za-z-]+$/;
	/**
	* Module exports.
	* @public
	*/
	exports.format = format;
	exports.parse = parse;
	/**
	* Format object to media type.
	*
	* @param {object} obj
	* @return {string}
	* @public
	*/
	function format(obj) {
		if (!obj || typeof obj !== "object") throw new TypeError("argument obj is required");
		var parameters = obj.parameters;
		var type = obj.type;
		if (!type || !TYPE_REGEXP.test(type)) throw new TypeError("invalid type");
		var string = type;
		if (parameters && typeof parameters === "object") {
			var param;
			var params = Object.keys(parameters).sort();
			for (var i = 0; i < params.length; i++) {
				param = params[i];
				if (!TOKEN_REGEXP.test(param)) throw new TypeError("invalid parameter name");
				string += "; " + param + "=" + qstring(parameters[param]);
			}
		}
		return string;
	}
	/**
	* Parse media type to object.
	*
	* @param {string|object} string
	* @return {Object}
	* @public
	*/
	function parse(string) {
		if (!string) throw new TypeError("argument string is required");
		var header = typeof string === "object" ? getcontenttype(string) : string;
		if (typeof header !== "string") throw new TypeError("argument string is required to be a string");
		var index = header.indexOf(";");
		var type = index !== -1 ? header.slice(0, index).trim() : header.trim();
		if (!TYPE_REGEXP.test(type)) throw new TypeError("invalid media type");
		var obj = new ContentType(type.toLowerCase());
		if (index !== -1) {
			var key;
			var match;
			var value;
			PARAM_REGEXP.lastIndex = index;
			while (match = PARAM_REGEXP.exec(header)) {
				if (match.index !== index) throw new TypeError("invalid parameter format");
				index += match[0].length;
				key = match[1].toLowerCase();
				value = match[2];
				if (value.charCodeAt(0) === 34) {
					value = value.slice(1, -1);
					if (value.indexOf("\\") !== -1) value = value.replace(QESC_REGEXP, "$1");
				}
				obj.parameters[key] = value;
			}
			if (index !== header.length) throw new TypeError("invalid parameter format");
		}
		return obj;
	}
	/**
	* Get content-type from req/res objects.
	*
	* @param {object}
	* @return {Object}
	* @private
	*/
	function getcontenttype(obj) {
		var header;
		if (typeof obj.getHeader === "function") header = obj.getHeader("content-type");
		else if (typeof obj.headers === "object") header = obj.headers && obj.headers["content-type"];
		if (typeof header !== "string") throw new TypeError("content-type header is missing from object");
		return header;
	}
	/**
	* Quote a string if necessary.
	*
	* @param {string} val
	* @return {string}
	* @private
	*/
	function qstring(val) {
		var str = String(val);
		if (TOKEN_REGEXP.test(str)) return str;
		if (str.length > 0 && !TEXT_REGEXP.test(str)) throw new TypeError("invalid parameter value");
		return "\"" + str.replace(QUOTE_REGEXP, "\\$1") + "\"";
	}
	/**
	* Class to represent a content type.
	* @private
	*/
	function ContentType(type) {
		this.parameters = Object.create(null);
		this.type = type;
	}
}));
//#endregion
//#region node_modules/media-typer/index.js
/*!
* media-typer
* Copyright(c) 2014-2017 Douglas Christopher Wilson
* MIT Licensed
*/
var require_media_typer = /* @__PURE__ */ __commonJSMin(((exports) => {
	/**
	* RegExp to match type in RFC 6838
	*
	* type-name = restricted-name
	* subtype-name = restricted-name
	* restricted-name = restricted-name-first *126restricted-name-chars
	* restricted-name-first  = ALPHA / DIGIT
	* restricted-name-chars  = ALPHA / DIGIT / "!" / "#" /
	*                          "$" / "&" / "-" / "^" / "_"
	* restricted-name-chars =/ "." ; Characters before first dot always
	*                              ; specify a facet name
	* restricted-name-chars =/ "+" ; Characters after last plus always
	*                              ; specify a structured syntax suffix
	* ALPHA =  %x41-5A / %x61-7A   ; A-Z / a-z
	* DIGIT =  %x30-39             ; 0-9
	*/
	var SUBTYPE_NAME_REGEXP = /^[A-Za-z0-9][A-Za-z0-9!#$&^_.-]{0,126}$/;
	var TYPE_NAME_REGEXP = /^[A-Za-z0-9][A-Za-z0-9!#$&^_-]{0,126}$/;
	var TYPE_REGEXP = /^ *([A-Za-z0-9][A-Za-z0-9!#$&^_-]{0,126})\/([A-Za-z0-9][A-Za-z0-9!#$&^_.+-]{0,126}) *$/;
	/**
	* Module exports.
	*/
	exports.format = format;
	exports.parse = parse;
	exports.test = test;
	/**
	* Format object to media type.
	*
	* @param {object} obj
	* @return {string}
	* @public
	*/
	function format(obj) {
		if (!obj || typeof obj !== "object") throw new TypeError("argument obj is required");
		var subtype = obj.subtype;
		var suffix = obj.suffix;
		var type = obj.type;
		if (!type || !TYPE_NAME_REGEXP.test(type)) throw new TypeError("invalid type");
		if (!subtype || !SUBTYPE_NAME_REGEXP.test(subtype)) throw new TypeError("invalid subtype");
		var string = type + "/" + subtype;
		if (suffix) {
			if (!TYPE_NAME_REGEXP.test(suffix)) throw new TypeError("invalid suffix");
			string += "+" + suffix;
		}
		return string;
	}
	/**
	* Test media type.
	*
	* @param {string} string
	* @return {object}
	* @public
	*/
	function test(string) {
		if (!string) throw new TypeError("argument string is required");
		if (typeof string !== "string") throw new TypeError("argument string is required to be a string");
		return TYPE_REGEXP.test(string.toLowerCase());
	}
	/**
	* Parse media type to object.
	*
	* @param {string} string
	* @return {object}
	* @public
	*/
	function parse(string) {
		if (!string) throw new TypeError("argument string is required");
		if (typeof string !== "string") throw new TypeError("argument string is required to be a string");
		var match = TYPE_REGEXP.exec(string.toLowerCase());
		if (!match) throw new TypeError("invalid media type");
		var type = match[1];
		var subtype = match[2];
		var suffix;
		var index = subtype.lastIndexOf("+");
		if (index !== -1) {
			suffix = subtype.substr(index + 1);
			subtype = subtype.substr(0, index);
		}
		return new MediaType(type, subtype, suffix);
	}
	/**
	* Class for MediaType object.
	* @public
	*/
	function MediaType(type, subtype, suffix) {
		this.type = type;
		this.subtype = subtype;
		this.suffix = suffix;
	}
}));
//#endregion
//#region node_modules/music-metadata/lib/matroska/types.js
var require_types = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.TrackType = exports.TargetType = exports.DataType = void 0;
	(function(DataType) {
		DataType[DataType["string"] = 0] = "string";
		DataType[DataType["uint"] = 1] = "uint";
		DataType[DataType["uid"] = 2] = "uid";
		DataType[DataType["bool"] = 3] = "bool";
		DataType[DataType["binary"] = 4] = "binary";
		DataType[DataType["float"] = 5] = "float";
	})(exports.DataType || (exports.DataType = {}));
	(function(TargetType) {
		TargetType[TargetType["shot"] = 10] = "shot";
		TargetType[TargetType["scene"] = 20] = "scene";
		TargetType[TargetType["track"] = 30] = "track";
		TargetType[TargetType["part"] = 40] = "part";
		TargetType[TargetType["album"] = 50] = "album";
		TargetType[TargetType["edition"] = 60] = "edition";
		TargetType[TargetType["collection"] = 70] = "collection";
	})(exports.TargetType || (exports.TargetType = {}));
	(function(TrackType) {
		TrackType[TrackType["video"] = 1] = "video";
		TrackType[TrackType["audio"] = 2] = "audio";
		TrackType[TrackType["complex"] = 3] = "complex";
		TrackType[TrackType["logo"] = 4] = "logo";
		TrackType[TrackType["subtitle"] = 17] = "subtitle";
		TrackType[TrackType["button"] = 18] = "button";
		TrackType[TrackType["control"] = 32] = "control";
	})(exports.TrackType || (exports.TrackType = {}));
}));
//#endregion
//#region node_modules/music-metadata/lib/type.js
var require_type = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.TrackType = void 0;
	var types_1 = require_types();
	Object.defineProperty(exports, "TrackType", {
		enumerable: true,
		get: function() {
			return types_1.TrackType;
		}
	});
}));
//#endregion
//#region node_modules/music-metadata/lib/common/GenericTagTypes.js
var require_GenericTagTypes = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.isUnique = exports.isSingleton = exports.commonTags = void 0;
	exports.commonTags = {
		year: { multiple: false },
		track: { multiple: false },
		disk: { multiple: false },
		title: { multiple: false },
		artist: { multiple: false },
		artists: {
			multiple: true,
			unique: true
		},
		albumartist: { multiple: false },
		album: { multiple: false },
		date: { multiple: false },
		originaldate: { multiple: false },
		originalyear: { multiple: false },
		comment: {
			multiple: true,
			unique: false
		},
		genre: {
			multiple: true,
			unique: true
		},
		picture: {
			multiple: true,
			unique: true
		},
		composer: {
			multiple: true,
			unique: true
		},
		lyrics: {
			multiple: true,
			unique: false
		},
		albumsort: {
			multiple: false,
			unique: true
		},
		titlesort: {
			multiple: false,
			unique: true
		},
		work: {
			multiple: false,
			unique: true
		},
		artistsort: {
			multiple: false,
			unique: true
		},
		albumartistsort: {
			multiple: false,
			unique: true
		},
		composersort: {
			multiple: false,
			unique: true
		},
		lyricist: {
			multiple: true,
			unique: true
		},
		writer: {
			multiple: true,
			unique: true
		},
		conductor: {
			multiple: true,
			unique: true
		},
		remixer: {
			multiple: true,
			unique: true
		},
		arranger: {
			multiple: true,
			unique: true
		},
		engineer: {
			multiple: true,
			unique: true
		},
		producer: {
			multiple: true,
			unique: true
		},
		technician: {
			multiple: true,
			unique: true
		},
		djmixer: {
			multiple: true,
			unique: true
		},
		mixer: {
			multiple: true,
			unique: true
		},
		label: {
			multiple: true,
			unique: true
		},
		grouping: { multiple: false },
		subtitle: { multiple: true },
		discsubtitle: { multiple: false },
		totaltracks: { multiple: false },
		totaldiscs: { multiple: false },
		compilation: { multiple: false },
		rating: { multiple: true },
		bpm: { multiple: false },
		mood: { multiple: false },
		media: { multiple: false },
		catalognumber: {
			multiple: true,
			unique: true
		},
		tvShow: { multiple: false },
		tvShowSort: { multiple: false },
		tvSeason: { multiple: false },
		tvEpisode: { multiple: false },
		tvEpisodeId: { multiple: false },
		tvNetwork: { multiple: false },
		podcast: { multiple: false },
		podcasturl: { multiple: false },
		releasestatus: { multiple: false },
		releasetype: { multiple: true },
		releasecountry: { multiple: false },
		script: { multiple: false },
		language: { multiple: false },
		copyright: { multiple: false },
		license: { multiple: false },
		encodedby: { multiple: false },
		encodersettings: { multiple: false },
		gapless: { multiple: false },
		barcode: { multiple: false },
		isrc: { multiple: true },
		asin: { multiple: false },
		musicbrainz_recordingid: { multiple: false },
		musicbrainz_trackid: { multiple: false },
		musicbrainz_albumid: { multiple: false },
		musicbrainz_artistid: { multiple: true },
		musicbrainz_albumartistid: { multiple: true },
		musicbrainz_releasegroupid: { multiple: false },
		musicbrainz_workid: { multiple: false },
		musicbrainz_trmid: { multiple: false },
		musicbrainz_discid: { multiple: false },
		acoustid_id: { multiple: false },
		acoustid_fingerprint: { multiple: false },
		musicip_puid: { multiple: false },
		musicip_fingerprint: { multiple: false },
		website: { multiple: false },
		"performer:instrument": {
			multiple: true,
			unique: true
		},
		averageLevel: { multiple: false },
		peakLevel: { multiple: false },
		notes: {
			multiple: true,
			unique: false
		},
		key: { multiple: false },
		originalalbum: { multiple: false },
		originalartist: { multiple: false },
		discogs_artist_id: {
			multiple: true,
			unique: true
		},
		discogs_release_id: { multiple: false },
		discogs_label_id: { multiple: false },
		discogs_master_release_id: { multiple: false },
		discogs_votes: { multiple: false },
		discogs_rating: { multiple: false },
		replaygain_track_peak: { multiple: false },
		replaygain_track_gain: { multiple: false },
		replaygain_album_peak: { multiple: false },
		replaygain_album_gain: { multiple: false },
		replaygain_track_minmax: { multiple: false },
		replaygain_album_minmax: { multiple: false },
		replaygain_undo: { multiple: false },
		description: { multiple: true },
		longDescription: { multiple: false },
		category: { multiple: true },
		hdVideo: { multiple: false },
		keywords: { multiple: true },
		movement: { multiple: false },
		movementIndex: { multiple: false },
		movementTotal: { multiple: false },
		podcastId: { multiple: false },
		showMovement: { multiple: false },
		stik: { multiple: false }
	};
	/**
	* @param alias Name of common tag
	* @returns {boolean|*} true if given alias is mapped as a singleton', otherwise false
	*/
	function isSingleton(alias) {
		return exports.commonTags.hasOwnProperty(alias) && !exports.commonTags[alias].multiple;
	}
	exports.isSingleton = isSingleton;
	/**
	* @param alias Common (generic) tag
	* @returns {boolean|*} true if given alias is a singleton or explicitly marked as unique
	*/
	function isUnique(alias) {
		return !exports.commonTags[alias].multiple || exports.commonTags[alias].unique;
	}
	exports.isUnique = isUnique;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/GenericTagMapper.js
var require_GenericTagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.CommonTagMapper = void 0;
	var CommonTagMapper = class {
		static toIntOrNull(str) {
			const cleaned = parseInt(str, 10);
			return isNaN(cleaned) ? null : cleaned;
		}
		static normalizeTrack(origVal) {
			const split = origVal.toString().split("/");
			return {
				no: parseInt(split[0], 10) || null,
				of: parseInt(split[1], 10) || null
			};
		}
		constructor(tagTypes, tagMap) {
			this.tagTypes = tagTypes;
			this.tagMap = tagMap;
		}
		/**
		* Process and set common tags
		* write common tags to
		* @param tag Native tag
		* @param warnings Register warnings
		* @return common name
		*/
		mapGenericTag(tag, warnings) {
			tag = {
				id: tag.id,
				value: tag.value
			};
			this.postMap(tag, warnings);
			const id = this.getCommonName(tag.id);
			return id ? {
				id,
				value: tag.value
			} : null;
		}
		/**
		* Convert native tag key to common tag key
		* @tag  Native header tag
		* @return common tag name (alias)
		*/
		getCommonName(tag) {
			return this.tagMap[tag];
		}
		/**
		* Handle post mapping exceptions / correction
		* @param tag Tag e.g. {"©alb", "Buena Vista Social Club")
		* @param warnings Used to register warnings
		*/
		postMap(tag, warnings) {}
	};
	CommonTagMapper.maxRatingScore = 1;
	exports.CommonTagMapper = CommonTagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v1/ID3v1TagMap.js
var require_ID3v1TagMap = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ID3v1TagMapper = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	/**
	* ID3v1 tag mappings
	*/
	var id3v1TagMap = {
		title: "title",
		artist: "artist",
		album: "album",
		year: "year",
		comment: "comment",
		track: "track",
		genre: "genre"
	};
	var ID3v1TagMapper = class extends GenericTagMapper_1.CommonTagMapper {
		constructor() {
			super(["ID3v1"], id3v1TagMap);
		}
	};
	exports.ID3v1TagMapper = ID3v1TagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/CaseInsensitiveTagMap.js
var require_CaseInsensitiveTagMap = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.CaseInsensitiveTagMap = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	var CaseInsensitiveTagMap = class extends GenericTagMapper_1.CommonTagMapper {
		constructor(tagTypes, tagMap) {
			const upperCaseMap = {};
			for (const tag of Object.keys(tagMap)) upperCaseMap[tag.toUpperCase()] = tagMap[tag];
			super(tagTypes, upperCaseMap);
		}
		/**
		* @tag  Native header tag
		* @return common tag name (alias)
		*/
		getCommonName(tag) {
			return this.tagMap[tag.toUpperCase()];
		}
	};
	exports.CaseInsensitiveTagMap = CaseInsensitiveTagMap;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/Util.js
var require_Util = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.toRatio = exports.dbToRatio = exports.ratioToDb = exports.a2hex = exports.isBitSet = exports.getBitAllignedNumber = exports.stripNulls = exports.decodeString = exports.trimRightNull = exports.findZero = exports.getBit = void 0;
	function getBit(buf, off, bit) {
		return (buf[off] & 1 << bit) !== 0;
	}
	exports.getBit = getBit;
	/**
	* Found delimiting zero in uint8Array
	* @param uint8Array Uint8Array to find the zero delimiter in
	* @param start Offset in uint8Array
	* @param end Last position to parse in uint8Array
	* @param encoding The string encoding used
	* @return Absolute position on uint8Array where zero found
	*/
	function findZero(uint8Array, start, end, encoding) {
		let i = start;
		if (encoding === "utf16le") {
			while (uint8Array[i] !== 0 || uint8Array[i + 1] !== 0) {
				if (i >= end) return end;
				i += 2;
			}
			return i;
		} else {
			while (uint8Array[i] !== 0) {
				if (i >= end) return end;
				i++;
			}
			return i;
		}
	}
	exports.findZero = findZero;
	function trimRightNull(x) {
		const pos0 = x.indexOf("\0");
		return pos0 === -1 ? x : x.substr(0, pos0);
	}
	exports.trimRightNull = trimRightNull;
	function swapBytes(uint8Array) {
		const l = uint8Array.length;
		if ((l & 1) !== 0) throw new Error("Buffer length must be even");
		for (let i = 0; i < l; i += 2) {
			const a = uint8Array[i];
			uint8Array[i] = uint8Array[i + 1];
			uint8Array[i + 1] = a;
		}
		return uint8Array;
	}
	/**
	* Decode string
	*/
	function decodeString(uint8Array, encoding) {
		if (uint8Array[0] === 255 && uint8Array[1] === 254) return decodeString(uint8Array.subarray(2), encoding);
		else if (encoding === "utf16le" && uint8Array[0] === 254 && uint8Array[1] === 255) {
			if ((uint8Array.length & 1) !== 0) throw new Error("Expected even number of octets for 16-bit unicode string");
			return decodeString(swapBytes(uint8Array), encoding);
		}
		return Buffer.from(uint8Array).toString(encoding);
	}
	exports.decodeString = decodeString;
	function stripNulls(str) {
		str = str.replace(/^\x00+/g, "");
		str = str.replace(/\x00+$/g, "");
		return str;
	}
	exports.stripNulls = stripNulls;
	/**
	* Read bit-aligned number start from buffer
	* Total offset in bits = byteOffset * 8 + bitOffset
	* @param source Byte buffer
	* @param byteOffset Starting offset in bytes
	* @param bitOffset Starting offset in bits: 0 = lsb
	* @param len Length of number in bits
	* @return Decoded bit aligned number
	*/
	function getBitAllignedNumber(source, byteOffset, bitOffset, len) {
		const byteOff = byteOffset + ~~(bitOffset / 8);
		const bitOff = bitOffset % 8;
		let value = source[byteOff];
		value &= 255 >> bitOff;
		const bitsRead = 8 - bitOff;
		const bitsLeft = len - bitsRead;
		if (bitsLeft < 0) value >>= 8 - bitOff - len;
		else if (bitsLeft > 0) {
			value <<= bitsLeft;
			value |= getBitAllignedNumber(source, byteOffset, bitOffset + bitsRead, bitsLeft);
		}
		return value;
	}
	exports.getBitAllignedNumber = getBitAllignedNumber;
	/**
	* Read bit-aligned number start from buffer
	* Total offset in bits = byteOffset * 8 + bitOffset
	* @param source Byte Uint8Array
	* @param byteOffset Starting offset in bytes
	* @param bitOffset Starting offset in bits: 0 = most significant bit, 7 is the least significant bit
	* @return True if bit is set
	*/
	function isBitSet(source, byteOffset, bitOffset) {
		return getBitAllignedNumber(source, byteOffset, bitOffset, 1) === 1;
	}
	exports.isBitSet = isBitSet;
	function a2hex(str) {
		const arr = [];
		for (let i = 0, l = str.length; i < l; i++) {
			const hex = Number(str.charCodeAt(i)).toString(16);
			arr.push(hex.length === 1 ? "0" + hex : hex);
		}
		return arr.join(" ");
	}
	exports.a2hex = a2hex;
	/**
	* Convert power ratio to DB
	* ratio: [0..1]
	*/
	function ratioToDb(ratio) {
		return 10 * Math.log10(ratio);
	}
	exports.ratioToDb = ratioToDb;
	/**
	* Convert dB to ratio
	* db Decibels
	*/
	function dbToRatio(dB) {
		return Math.pow(10, dB / 10);
	}
	exports.dbToRatio = dbToRatio;
	/**
	* Convert replay gain to ratio and Decibel
	* @param value string holding a ratio like '0.034' or '-7.54 dB'
	*/
	function toRatio(value) {
		const ps = value.split(" ").map((p) => p.trim().toLowerCase());
		if (ps.length >= 1) {
			const v = parseFloat(ps[0]);
			return ps.length === 2 && ps[1] === "db" ? {
				dB: v,
				ratio: dbToRatio(v)
			} : {
				dB: ratioToDb(v),
				ratio: v
			};
		}
	}
	exports.toRatio = toRatio;
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v2/ID3v24TagMapper.js
var require_ID3v24TagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ID3v24TagMapper = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	var CaseInsensitiveTagMap_1 = require_CaseInsensitiveTagMap();
	var util = require_Util();
	/**
	* ID3v2.3/ID3v2.4 tag mappings
	*/
	var id3v24TagMap = {
		TIT2: "title",
		TPE1: "artist",
		"TXXX:Artists": "artists",
		TPE2: "albumartist",
		TALB: "album",
		TDRV: "date",
		/**
		* Original release year
		*/
		TORY: "originalyear",
		TPOS: "disk",
		TCON: "genre",
		APIC: "picture",
		TCOM: "composer",
		"USLT:description": "lyrics",
		TSOA: "albumsort",
		TSOT: "titlesort",
		TOAL: "originalalbum",
		TSOP: "artistsort",
		TSO2: "albumartistsort",
		TSOC: "composersort",
		TEXT: "lyricist",
		"TXXX:Writer": "writer",
		TPE3: "conductor",
		TPE4: "remixer",
		"IPLS:arranger": "arranger",
		"IPLS:engineer": "engineer",
		"IPLS:producer": "producer",
		"IPLS:DJ-mix": "djmixer",
		"IPLS:mix": "mixer",
		TPUB: "label",
		TIT1: "grouping",
		TIT3: "subtitle",
		TRCK: "track",
		TCMP: "compilation",
		POPM: "rating",
		TBPM: "bpm",
		TMED: "media",
		"TXXX:CATALOGNUMBER": "catalognumber",
		"TXXX:MusicBrainz Album Status": "releasestatus",
		"TXXX:MusicBrainz Album Type": "releasetype",
		/**
		* Release country as documented: https://picard.musicbrainz.org/docs/mappings/#cite_note-0
		*/
		"TXXX:MusicBrainz Album Release Country": "releasecountry",
		/**
		* Release country as implemented // ToDo: report
		*/
		"TXXX:RELEASECOUNTRY": "releasecountry",
		"TXXX:SCRIPT": "script",
		TLAN: "language",
		TCOP: "copyright",
		WCOP: "license",
		TENC: "encodedby",
		TSSE: "encodersettings",
		"TXXX:BARCODE": "barcode",
		"TXXX:ISRC": "isrc",
		TSRC: "isrc",
		"TXXX:ASIN": "asin",
		"TXXX:originalyear": "originalyear",
		"UFID:http://musicbrainz.org": "musicbrainz_recordingid",
		"TXXX:MusicBrainz Release Track Id": "musicbrainz_trackid",
		"TXXX:MusicBrainz Album Id": "musicbrainz_albumid",
		"TXXX:MusicBrainz Artist Id": "musicbrainz_artistid",
		"TXXX:MusicBrainz Album Artist Id": "musicbrainz_albumartistid",
		"TXXX:MusicBrainz Release Group Id": "musicbrainz_releasegroupid",
		"TXXX:MusicBrainz Work Id": "musicbrainz_workid",
		"TXXX:MusicBrainz TRM Id": "musicbrainz_trmid",
		"TXXX:MusicBrainz Disc Id": "musicbrainz_discid",
		"TXXX:ACOUSTID_ID": "acoustid_id",
		"TXXX:Acoustid Id": "acoustid_id",
		"TXXX:Acoustid Fingerprint": "acoustid_fingerprint",
		"TXXX:MusicIP PUID": "musicip_puid",
		"TXXX:MusicMagic Fingerprint": "musicip_fingerprint",
		WOAR: "website",
		TDRC: "date",
		TYER: "year",
		TDOR: "originaldate",
		"TIPL:arranger": "arranger",
		"TIPL:engineer": "engineer",
		"TIPL:producer": "producer",
		"TIPL:DJ-mix": "djmixer",
		"TIPL:mix": "mixer",
		TMOO: "mood",
		SYLT: "lyrics",
		TSST: "discsubtitle",
		TKEY: "key",
		COMM: "comment",
		TOPE: "originalartist",
		"PRIV:AverageLevel": "averageLevel",
		"PRIV:PeakLevel": "peakLevel",
		"TXXX:DISCOGS_ARTIST_ID": "discogs_artist_id",
		"TXXX:DISCOGS_ARTISTS": "artists",
		"TXXX:DISCOGS_ARTIST_NAME": "artists",
		"TXXX:DISCOGS_ALBUM_ARTISTS": "albumartist",
		"TXXX:DISCOGS_CATALOG": "catalognumber",
		"TXXX:DISCOGS_COUNTRY": "releasecountry",
		"TXXX:DISCOGS_DATE": "originaldate",
		"TXXX:DISCOGS_LABEL": "label",
		"TXXX:DISCOGS_LABEL_ID": "discogs_label_id",
		"TXXX:DISCOGS_MASTER_RELEASE_ID": "discogs_master_release_id",
		"TXXX:DISCOGS_RATING": "discogs_rating",
		"TXXX:DISCOGS_RELEASED": "date",
		"TXXX:DISCOGS_RELEASE_ID": "discogs_release_id",
		"TXXX:DISCOGS_VOTES": "discogs_votes",
		"TXXX:CATALOGID": "catalognumber",
		"TXXX:STYLE": "genre",
		"TXXX:REPLAYGAIN_TRACK_PEAK": "replaygain_track_peak",
		"TXXX:REPLAYGAIN_TRACK_GAIN": "replaygain_track_gain",
		"TXXX:REPLAYGAIN_ALBUM_PEAK": "replaygain_album_peak",
		"TXXX:REPLAYGAIN_ALBUM_GAIN": "replaygain_album_gain",
		"TXXX:MP3GAIN_MINMAX": "replaygain_track_minmax",
		"TXXX:MP3GAIN_ALBUM_MINMAX": "replaygain_album_minmax",
		"TXXX:MP3GAIN_UNDO": "replaygain_undo",
		MVNM: "movement",
		MVIN: "movementIndex",
		PCST: "podcast",
		TCAT: "category",
		TDES: "description",
		TDRL: "date",
		TGID: "podcastId",
		TKWD: "keywords",
		WFED: "podcasturl"
	};
	exports.ID3v24TagMapper = class ID3v24TagMapper extends CaseInsensitiveTagMap_1.CaseInsensitiveTagMap {
		static toRating(popm) {
			return {
				source: popm.email,
				rating: popm.rating > 0 ? (popm.rating - 1) / 254 * GenericTagMapper_1.CommonTagMapper.maxRatingScore : void 0
			};
		}
		constructor() {
			super(["ID3v2.3", "ID3v2.4"], id3v24TagMap);
		}
		/**
		* Handle post mapping exceptions / correction
		* @param tag to post map
		* @param warnings Wil be used to register (collect) warnings
		* @return Common value e.g. "Buena Vista Social Club"
		*/
		postMap(tag, warnings) {
			switch (tag.id) {
				case "UFID":
					if (tag.value.owner_identifier === "http://musicbrainz.org") {
						tag.id += ":" + tag.value.owner_identifier;
						tag.value = util.decodeString(tag.value.identifier, "latin1");
					}
					break;
				case "PRIV":
					switch (tag.value.owner_identifier) {
						case "AverageLevel":
						case "PeakValue":
							tag.id += ":" + tag.value.owner_identifier;
							tag.value = tag.value.data.length === 4 ? tag.value.data.readUInt32LE(0) : null;
							if (tag.value === null) warnings.addWarning(`Failed to parse PRIV:PeakValue`);
							break;
						default: warnings.addWarning(`Unknown PRIV owner-identifier: ${tag.value.owner_identifier}`);
					}
					break;
				case "COMM":
					tag.value = tag.value ? tag.value.text : null;
					break;
				case "POPM":
					tag.value = ID3v24TagMapper.toRating(tag.value);
					break;
				default: break;
			}
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/asf/AsfTagMapper.js
var require_AsfTagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AsfTagMapper = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	/**
	* ASF Metadata tag mappings.
	* See http://msdn.microsoft.com/en-us/library/ms867702.aspx
	*/
	var asfTagMap = {
		Title: "title",
		Author: "artist",
		"WM/AlbumArtist": "albumartist",
		"WM/AlbumTitle": "album",
		"WM/Year": "date",
		"WM/OriginalReleaseTime": "originaldate",
		"WM/OriginalReleaseYear": "originalyear",
		Description: "comment",
		"WM/TrackNumber": "track",
		"WM/PartOfSet": "disk",
		"WM/Genre": "genre",
		"WM/Composer": "composer",
		"WM/Lyrics": "lyrics",
		"WM/AlbumSortOrder": "albumsort",
		"WM/TitleSortOrder": "titlesort",
		"WM/ArtistSortOrder": "artistsort",
		"WM/AlbumArtistSortOrder": "albumartistsort",
		"WM/ComposerSortOrder": "composersort",
		"WM/Writer": "lyricist",
		"WM/Conductor": "conductor",
		"WM/ModifiedBy": "remixer",
		"WM/Engineer": "engineer",
		"WM/Producer": "producer",
		"WM/DJMixer": "djmixer",
		"WM/Mixer": "mixer",
		"WM/Publisher": "label",
		"WM/ContentGroupDescription": "grouping",
		"WM/SubTitle": "subtitle",
		"WM/SetSubTitle": "discsubtitle",
		"WM/IsCompilation": "compilation",
		"WM/SharedUserRating": "rating",
		"WM/BeatsPerMinute": "bpm",
		"WM/Mood": "mood",
		"WM/Media": "media",
		"WM/CatalogNo": "catalognumber",
		"MusicBrainz/Album Status": "releasestatus",
		"MusicBrainz/Album Type": "releasetype",
		"MusicBrainz/Album Release Country": "releasecountry",
		"WM/Script": "script",
		"WM/Language": "language",
		Copyright: "copyright",
		LICENSE: "license",
		"WM/EncodedBy": "encodedby",
		"WM/EncodingSettings": "encodersettings",
		"WM/Barcode": "barcode",
		"WM/ISRC": "isrc",
		"MusicBrainz/Track Id": "musicbrainz_recordingid",
		"MusicBrainz/Release Track Id": "musicbrainz_trackid",
		"MusicBrainz/Album Id": "musicbrainz_albumid",
		"MusicBrainz/Artist Id": "musicbrainz_artistid",
		"MusicBrainz/Album Artist Id": "musicbrainz_albumartistid",
		"MusicBrainz/Release Group Id": "musicbrainz_releasegroupid",
		"MusicBrainz/Work Id": "musicbrainz_workid",
		"MusicBrainz/TRM Id": "musicbrainz_trmid",
		"MusicBrainz/Disc Id": "musicbrainz_discid",
		"Acoustid/Id": "acoustid_id",
		"Acoustid/Fingerprint": "acoustid_fingerprint",
		"MusicIP/PUID": "musicip_puid",
		"WM/ARTISTS": "artists",
		"WM/InitialKey": "key",
		ASIN: "asin",
		"WM/Work": "work",
		"WM/AuthorURL": "website",
		"WM/Picture": "picture"
	};
	exports.AsfTagMapper = class AsfTagMapper extends GenericTagMapper_1.CommonTagMapper {
		static toRating(rating) {
			return { rating: parseFloat(rating + 1) / 5 };
		}
		constructor() {
			super(["asf"], asfTagMap);
		}
		postMap(tag) {
			switch (tag.id) {
				case "WM/SharedUserRating":
					const keys = tag.id.split(":");
					tag.value = AsfTagMapper.toRating(tag.value);
					tag.id = keys[0];
					break;
			}
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v2/ID3v22TagMapper.js
var require_ID3v22TagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ID3v22TagMapper = exports.id3v22TagMap = void 0;
	var CaseInsensitiveTagMap_1 = require_CaseInsensitiveTagMap();
	/**
	* ID3v2.2 tag mappings
	*/
	exports.id3v22TagMap = {
		TT2: "title",
		TP1: "artist",
		TP2: "albumartist",
		TAL: "album",
		TYE: "year",
		COM: "comment",
		TRK: "track",
		TPA: "disk",
		TCO: "genre",
		PIC: "picture",
		TCM: "composer",
		TOR: "originaldate",
		TOT: "originalalbum",
		TXT: "lyricist",
		TP3: "conductor",
		TPB: "label",
		TT1: "grouping",
		TT3: "subtitle",
		TLA: "language",
		TCR: "copyright",
		WCP: "license",
		TEN: "encodedby",
		TSS: "encodersettings",
		WAR: "website",
		"COM:iTunPGAP": "gapless",
		PCS: "podcast",
		TCP: "compilation",
		TDR: "date",
		TS2: "albumartistsort",
		TSA: "albumsort",
		TSC: "composersort",
		TSP: "artistsort",
		TST: "titlesort",
		WFD: "podcasturl",
		TBP: "bpm"
	};
	var ID3v22TagMapper = class extends CaseInsensitiveTagMap_1.CaseInsensitiveTagMap {
		constructor() {
			super(["ID3v2.2"], exports.id3v22TagMap);
		}
	};
	exports.ID3v22TagMapper = ID3v22TagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/apev2/APEv2TagMapper.js
var require_APEv2TagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.APEv2TagMapper = void 0;
	var CaseInsensitiveTagMap_1 = require_CaseInsensitiveTagMap();
	/**
	* ID3v2.2 tag mappings
	*/
	var apev2TagMap = {
		Title: "title",
		Artist: "artist",
		Artists: "artists",
		"Album Artist": "albumartist",
		Album: "album",
		Year: "date",
		Originalyear: "originalyear",
		Originaldate: "originaldate",
		Comment: "comment",
		Track: "track",
		Disc: "disk",
		DISCNUMBER: "disk",
		Genre: "genre",
		"Cover Art (Front)": "picture",
		"Cover Art (Back)": "picture",
		Composer: "composer",
		Lyrics: "lyrics",
		ALBUMSORT: "albumsort",
		TITLESORT: "titlesort",
		WORK: "work",
		ARTISTSORT: "artistsort",
		ALBUMARTISTSORT: "albumartistsort",
		COMPOSERSORT: "composersort",
		Lyricist: "lyricist",
		Writer: "writer",
		Conductor: "conductor",
		MixArtist: "remixer",
		Arranger: "arranger",
		Engineer: "engineer",
		Producer: "producer",
		DJMixer: "djmixer",
		Mixer: "mixer",
		Label: "label",
		Grouping: "grouping",
		Subtitle: "subtitle",
		DiscSubtitle: "discsubtitle",
		Compilation: "compilation",
		BPM: "bpm",
		Mood: "mood",
		Media: "media",
		CatalogNumber: "catalognumber",
		MUSICBRAINZ_ALBUMSTATUS: "releasestatus",
		MUSICBRAINZ_ALBUMTYPE: "releasetype",
		RELEASECOUNTRY: "releasecountry",
		Script: "script",
		Language: "language",
		Copyright: "copyright",
		LICENSE: "license",
		EncodedBy: "encodedby",
		EncoderSettings: "encodersettings",
		Barcode: "barcode",
		ISRC: "isrc",
		ASIN: "asin",
		musicbrainz_trackid: "musicbrainz_recordingid",
		musicbrainz_releasetrackid: "musicbrainz_trackid",
		MUSICBRAINZ_ALBUMID: "musicbrainz_albumid",
		MUSICBRAINZ_ARTISTID: "musicbrainz_artistid",
		MUSICBRAINZ_ALBUMARTISTID: "musicbrainz_albumartistid",
		MUSICBRAINZ_RELEASEGROUPID: "musicbrainz_releasegroupid",
		MUSICBRAINZ_WORKID: "musicbrainz_workid",
		MUSICBRAINZ_TRMID: "musicbrainz_trmid",
		MUSICBRAINZ_DISCID: "musicbrainz_discid",
		Acoustid_Id: "acoustid_id",
		ACOUSTID_FINGERPRINT: "acoustid_fingerprint",
		MUSICIP_PUID: "musicip_puid",
		Weblink: "website",
		REPLAYGAIN_TRACK_GAIN: "replaygain_track_gain",
		REPLAYGAIN_TRACK_PEAK: "replaygain_track_peak",
		MP3GAIN_MINMAX: "replaygain_track_minmax",
		MP3GAIN_UNDO: "replaygain_undo"
	};
	var APEv2TagMapper = class extends CaseInsensitiveTagMap_1.CaseInsensitiveTagMap {
		constructor() {
			super(["APEv2"], apev2TagMap);
		}
	};
	exports.APEv2TagMapper = APEv2TagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/mp4/MP4TagMapper.js
var require_MP4TagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MP4TagMapper = exports.tagType = void 0;
	var CaseInsensitiveTagMap_1 = require_CaseInsensitiveTagMap();
	/**
	* Ref: https://github.com/sergiomb2/libmp4v2/wiki/iTunesMetadata
	*/
	var mp4TagMap = {
		"©nam": "title",
		"©ART": "artist",
		aART: "albumartist",
		/**
		* ToDo: Album artist seems to be stored here while Picard documentation says: aART
		*/
		"----:com.apple.iTunes:Band": "albumartist",
		"©alb": "album",
		"©day": "date",
		"©cmt": "comment",
		"©com": "comment",
		trkn: "track",
		disk: "disk",
		"©gen": "genre",
		covr: "picture",
		"©wrt": "composer",
		"©lyr": "lyrics",
		soal: "albumsort",
		sonm: "titlesort",
		soar: "artistsort",
		soaa: "albumartistsort",
		soco: "composersort",
		"----:com.apple.iTunes:LYRICIST": "lyricist",
		"----:com.apple.iTunes:CONDUCTOR": "conductor",
		"----:com.apple.iTunes:REMIXER": "remixer",
		"----:com.apple.iTunes:ENGINEER": "engineer",
		"----:com.apple.iTunes:PRODUCER": "producer",
		"----:com.apple.iTunes:DJMIXER": "djmixer",
		"----:com.apple.iTunes:MIXER": "mixer",
		"----:com.apple.iTunes:LABEL": "label",
		"©grp": "grouping",
		"----:com.apple.iTunes:SUBTITLE": "subtitle",
		"----:com.apple.iTunes:DISCSUBTITLE": "discsubtitle",
		cpil: "compilation",
		tmpo: "bpm",
		"----:com.apple.iTunes:MOOD": "mood",
		"----:com.apple.iTunes:MEDIA": "media",
		"----:com.apple.iTunes:CATALOGNUMBER": "catalognumber",
		tvsh: "tvShow",
		tvsn: "tvSeason",
		tves: "tvEpisode",
		sosn: "tvShowSort",
		tven: "tvEpisodeId",
		tvnn: "tvNetwork",
		pcst: "podcast",
		purl: "podcasturl",
		"----:com.apple.iTunes:MusicBrainz Album Status": "releasestatus",
		"----:com.apple.iTunes:MusicBrainz Album Type": "releasetype",
		"----:com.apple.iTunes:MusicBrainz Album Release Country": "releasecountry",
		"----:com.apple.iTunes:SCRIPT": "script",
		"----:com.apple.iTunes:LANGUAGE": "language",
		cprt: "copyright",
		"©cpy": "copyright",
		"----:com.apple.iTunes:LICENSE": "license",
		"©too": "encodedby",
		pgap: "gapless",
		"----:com.apple.iTunes:BARCODE": "barcode",
		"----:com.apple.iTunes:ISRC": "isrc",
		"----:com.apple.iTunes:ASIN": "asin",
		"----:com.apple.iTunes:NOTES": "comment",
		"----:com.apple.iTunes:MusicBrainz Track Id": "musicbrainz_recordingid",
		"----:com.apple.iTunes:MusicBrainz Release Track Id": "musicbrainz_trackid",
		"----:com.apple.iTunes:MusicBrainz Album Id": "musicbrainz_albumid",
		"----:com.apple.iTunes:MusicBrainz Artist Id": "musicbrainz_artistid",
		"----:com.apple.iTunes:MusicBrainz Album Artist Id": "musicbrainz_albumartistid",
		"----:com.apple.iTunes:MusicBrainz Release Group Id": "musicbrainz_releasegroupid",
		"----:com.apple.iTunes:MusicBrainz Work Id": "musicbrainz_workid",
		"----:com.apple.iTunes:MusicBrainz TRM Id": "musicbrainz_trmid",
		"----:com.apple.iTunes:MusicBrainz Disc Id": "musicbrainz_discid",
		"----:com.apple.iTunes:Acoustid Id": "acoustid_id",
		"----:com.apple.iTunes:Acoustid Fingerprint": "acoustid_fingerprint",
		"----:com.apple.iTunes:MusicIP PUID": "musicip_puid",
		"----:com.apple.iTunes:fingerprint": "musicip_fingerprint",
		"----:com.apple.iTunes:replaygain_track_gain": "replaygain_track_gain",
		"----:com.apple.iTunes:replaygain_track_peak": "replaygain_track_peak",
		"----:com.apple.iTunes:replaygain_album_gain": "replaygain_album_gain",
		"----:com.apple.iTunes:replaygain_album_peak": "replaygain_album_peak",
		"----:com.apple.iTunes:replaygain_track_minmax": "replaygain_track_minmax",
		"----:com.apple.iTunes:replaygain_album_minmax": "replaygain_album_minmax",
		"----:com.apple.iTunes:replaygain_undo": "replaygain_undo",
		gnre: "genre",
		"----:com.apple.iTunes:ALBUMARTISTSORT": "albumartistsort",
		"----:com.apple.iTunes:ARTISTS": "artists",
		"----:com.apple.iTunes:ORIGINALDATE": "originaldate",
		"----:com.apple.iTunes:ORIGINALYEAR": "originalyear",
		desc: "description",
		ldes: "longDescription",
		"©mvn": "movement",
		"©mvi": "movementIndex",
		"©mvc": "movementTotal",
		"©wrk": "work",
		catg: "category",
		egid: "podcastId",
		hdvd: "hdVideo",
		keyw: "keywords",
		shwm: "showMovement",
		stik: "stik",
		rate: "rating"
	};
	exports.tagType = "iTunes";
	var MP4TagMapper = class extends CaseInsensitiveTagMap_1.CaseInsensitiveTagMap {
		constructor() {
			super([exports.tagType], mp4TagMap);
		}
		postMap(tag, warnings) {
			switch (tag.id) {
				case "rate":
					tag.value = {
						source: void 0,
						rating: parseFloat(tag.value) / 100
					};
					break;
			}
		}
	};
	exports.MP4TagMapper = MP4TagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/vorbis/VorbisTagMapper.js
var require_VorbisTagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.VorbisTagMapper = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	/**
	* Vorbis tag mappings
	*
	* Mapping from native header format to one or possibly more 'common' entries
	* The common entries aim to read the same information from different media files
	* independent of the underlying format
	*/
	var vorbisTagMap = {
		TITLE: "title",
		ARTIST: "artist",
		ARTISTS: "artists",
		ALBUMARTIST: "albumartist",
		"ALBUM ARTIST": "albumartist",
		ALBUM: "album",
		DATE: "date",
		ORIGINALDATE: "originaldate",
		ORIGINALYEAR: "originalyear",
		COMMENT: "comment",
		TRACKNUMBER: "track",
		DISCNUMBER: "disk",
		GENRE: "genre",
		METADATA_BLOCK_PICTURE: "picture",
		COMPOSER: "composer",
		LYRICS: "lyrics",
		ALBUMSORT: "albumsort",
		TITLESORT: "titlesort",
		WORK: "work",
		ARTISTSORT: "artistsort",
		ALBUMARTISTSORT: "albumartistsort",
		COMPOSERSORT: "composersort",
		LYRICIST: "lyricist",
		WRITER: "writer",
		CONDUCTOR: "conductor",
		REMIXER: "remixer",
		ARRANGER: "arranger",
		ENGINEER: "engineer",
		PRODUCER: "producer",
		DJMIXER: "djmixer",
		MIXER: "mixer",
		LABEL: "label",
		GROUPING: "grouping",
		SUBTITLE: "subtitle",
		DISCSUBTITLE: "discsubtitle",
		TRACKTOTAL: "totaltracks",
		DISCTOTAL: "totaldiscs",
		COMPILATION: "compilation",
		RATING: "rating",
		BPM: "bpm",
		KEY: "key",
		MOOD: "mood",
		MEDIA: "media",
		CATALOGNUMBER: "catalognumber",
		RELEASESTATUS: "releasestatus",
		RELEASETYPE: "releasetype",
		RELEASECOUNTRY: "releasecountry",
		SCRIPT: "script",
		LANGUAGE: "language",
		COPYRIGHT: "copyright",
		LICENSE: "license",
		ENCODEDBY: "encodedby",
		ENCODERSETTINGS: "encodersettings",
		BARCODE: "barcode",
		ISRC: "isrc",
		ASIN: "asin",
		MUSICBRAINZ_TRACKID: "musicbrainz_recordingid",
		MUSICBRAINZ_RELEASETRACKID: "musicbrainz_trackid",
		MUSICBRAINZ_ALBUMID: "musicbrainz_albumid",
		MUSICBRAINZ_ARTISTID: "musicbrainz_artistid",
		MUSICBRAINZ_ALBUMARTISTID: "musicbrainz_albumartistid",
		MUSICBRAINZ_RELEASEGROUPID: "musicbrainz_releasegroupid",
		MUSICBRAINZ_WORKID: "musicbrainz_workid",
		MUSICBRAINZ_TRMID: "musicbrainz_trmid",
		MUSICBRAINZ_DISCID: "musicbrainz_discid",
		ACOUSTID_ID: "acoustid_id",
		ACOUSTID_ID_FINGERPRINT: "acoustid_fingerprint",
		MUSICIP_PUID: "musicip_puid",
		WEBSITE: "website",
		NOTES: "notes",
		TOTALTRACKS: "totaltracks",
		TOTALDISCS: "totaldiscs",
		DISCOGS_ARTIST_ID: "discogs_artist_id",
		DISCOGS_ARTISTS: "artists",
		DISCOGS_ARTIST_NAME: "artists",
		DISCOGS_ALBUM_ARTISTS: "albumartist",
		DISCOGS_CATALOG: "catalognumber",
		DISCOGS_COUNTRY: "releasecountry",
		DISCOGS_DATE: "originaldate",
		DISCOGS_LABEL: "label",
		DISCOGS_LABEL_ID: "discogs_label_id",
		DISCOGS_MASTER_RELEASE_ID: "discogs_master_release_id",
		DISCOGS_RATING: "discogs_rating",
		DISCOGS_RELEASED: "date",
		DISCOGS_RELEASE_ID: "discogs_release_id",
		DISCOGS_VOTES: "discogs_votes",
		CATALOGID: "catalognumber",
		STYLE: "genre",
		REPLAYGAIN_TRACK_GAIN: "replaygain_track_gain",
		REPLAYGAIN_TRACK_PEAK: "replaygain_track_peak",
		REPLAYGAIN_ALBUM_GAIN: "replaygain_album_gain",
		REPLAYGAIN_ALBUM_PEAK: "replaygain_album_peak",
		REPLAYGAIN_MINMAX: "replaygain_track_minmax",
		REPLAYGAIN_ALBUM_MINMAX: "replaygain_album_minmax",
		REPLAYGAIN_UNDO: "replaygain_undo"
	};
	exports.VorbisTagMapper = class VorbisTagMapper extends GenericTagMapper_1.CommonTagMapper {
		static toRating(email, rating, maxScore) {
			return {
				source: email ? email.toLowerCase() : email,
				rating: parseFloat(rating) / maxScore * GenericTagMapper_1.CommonTagMapper.maxRatingScore
			};
		}
		constructor() {
			super(["vorbis"], vorbisTagMap);
		}
		postMap(tag) {
			if (tag.id === "RATING") tag.value = VorbisTagMapper.toRating(void 0, tag.value, 100);
			else if (tag.id.indexOf("RATING:") === 0) {
				const keys = tag.id.split(":");
				tag.value = VorbisTagMapper.toRating(keys[1], tag.value, 1);
				tag.id = keys[0];
			}
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/riff/RiffInfoTagMap.js
var require_RiffInfoTagMap = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.RiffInfoTagMapper = exports.riffInfoTagMap = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	/**
	* RIFF Info Tags; part of the EXIF 2.3
	* Ref: http://owl.phy.queensu.ca/~phil/exiftool/TagNames/RIFF.html#Info
	*/
	exports.riffInfoTagMap = {
		IART: "artist",
		ICRD: "date",
		INAM: "title",
		TITL: "title",
		IPRD: "album",
		ITRK: "track",
		IPRT: "track",
		COMM: "comment",
		ICMT: "comment",
		ICNT: "releasecountry",
		GNRE: "genre",
		IWRI: "writer",
		RATE: "rating",
		YEAR: "year",
		ISFT: "encodedby",
		CODE: "encodedby",
		TURL: "website",
		IGNR: "genre",
		IENG: "engineer",
		ITCH: "technician",
		IMED: "media",
		IRPD: "album"
	};
	var RiffInfoTagMapper = class extends GenericTagMapper_1.CommonTagMapper {
		constructor() {
			super(["exif"], exports.riffInfoTagMap);
		}
	};
	exports.RiffInfoTagMapper = RiffInfoTagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/matroska/MatroskaTagMapper.js
var require_MatroskaTagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MatroskaTagMapper = void 0;
	var CaseInsensitiveTagMap_1 = require_CaseInsensitiveTagMap();
	/**
	* EBML Tag map
	*/
	var ebmlTagMap = {
		"segment:title": "title",
		"album:ARTIST": "albumartist",
		"album:ARTISTSORT": "albumartistsort",
		"album:TITLE": "album",
		"album:DATE_RECORDED": "originaldate",
		"album:PART_NUMBER": "disk",
		"album:TOTAL_PARTS": "totaltracks",
		"track:ARTIST": "artist",
		"track:ARTISTSORT": "artistsort",
		"track:TITLE": "title",
		"track:PART_NUMBER": "track",
		"track:MUSICBRAINZ_TRACKID": "musicbrainz_recordingid",
		"track:MUSICBRAINZ_ALBUMID": "musicbrainz_albumid",
		"track:MUSICBRAINZ_ARTISTID": "musicbrainz_artistid",
		"track:PUBLISHER": "label",
		"track:GENRE": "genre",
		"track:ENCODER": "encodedby",
		"track:ENCODER_OPTIONS": "encodersettings",
		"edition:TOTAL_PARTS": "totaldiscs",
		picture: "picture"
	};
	var MatroskaTagMapper = class extends CaseInsensitiveTagMap_1.CaseInsensitiveTagMap {
		constructor() {
			super(["matroska"], ebmlTagMap);
		}
	};
	exports.MatroskaTagMapper = MatroskaTagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/aiff/AiffTagMap.js
var require_AiffTagMap = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AiffTagMapper = void 0;
	var GenericTagMapper_1 = require_GenericTagMapper();
	/**
	* ID3v1 tag mappings
	*/
	var tagMap = {
		NAME: "title",
		AUTH: "artist",
		"(c) ": "copyright",
		ANNO: "comment"
	};
	var AiffTagMapper = class extends GenericTagMapper_1.CommonTagMapper {
		constructor() {
			super(["AIFF"], tagMap);
		}
	};
	exports.AiffTagMapper = AiffTagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/CombinedTagMapper.js
var require_CombinedTagMapper = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.CombinedTagMapper = void 0;
	var ID3v1TagMap_1 = require_ID3v1TagMap();
	var ID3v24TagMapper_1 = require_ID3v24TagMapper();
	var AsfTagMapper_1 = require_AsfTagMapper();
	var ID3v22TagMapper_1 = require_ID3v22TagMapper();
	var APEv2TagMapper_1 = require_APEv2TagMapper();
	var MP4TagMapper_1 = require_MP4TagMapper();
	var VorbisTagMapper_1 = require_VorbisTagMapper();
	var RiffInfoTagMap_1 = require_RiffInfoTagMap();
	var MatroskaTagMapper_1 = require_MatroskaTagMapper();
	var AiffTagMap_1 = require_AiffTagMap();
	var CombinedTagMapper = class {
		constructor() {
			this.tagMappers = {};
			[
				new ID3v1TagMap_1.ID3v1TagMapper(),
				new ID3v22TagMapper_1.ID3v22TagMapper(),
				new ID3v24TagMapper_1.ID3v24TagMapper(),
				new MP4TagMapper_1.MP4TagMapper(),
				new MP4TagMapper_1.MP4TagMapper(),
				new VorbisTagMapper_1.VorbisTagMapper(),
				new APEv2TagMapper_1.APEv2TagMapper(),
				new AsfTagMapper_1.AsfTagMapper(),
				new RiffInfoTagMap_1.RiffInfoTagMapper(),
				new MatroskaTagMapper_1.MatroskaTagMapper(),
				new AiffTagMap_1.AiffTagMapper()
			].forEach((mapper) => {
				this.registerTagMapper(mapper);
			});
		}
		/**
		* Convert native to generic (common) tags
		* @param tagType Originating tag format
		* @param tag     Native tag to map to a generic tag id
		* @param warnings
		* @return Generic tag result (output of this function)
		*/
		mapTag(tagType, tag, warnings) {
			if (this.tagMappers[tagType]) return this.tagMappers[tagType].mapGenericTag(tag, warnings);
			throw new Error("No generic tag mapper defined for tag-format: " + tagType);
		}
		registerTagMapper(genericTagMapper) {
			for (const tagType of genericTagMapper.tagTypes) this.tagMappers[tagType] = genericTagMapper;
		}
	};
	exports.CombinedTagMapper = CombinedTagMapper;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/MetadataCollector.js
var require_MetadataCollector = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.joinArtists = exports.MetadataCollector = void 0;
	var type_1 = require_type();
	var debug_1 = require_browser$3();
	var GenericTagTypes_1 = require_GenericTagTypes();
	var CombinedTagMapper_1 = require_CombinedTagMapper();
	var GenericTagMapper_1 = require_GenericTagMapper();
	var Util_1 = require_Util();
	var FileType = require_core$1();
	var debug = (0, debug_1.default)("music-metadata:collector");
	var TagPriority = [
		"matroska",
		"APEv2",
		"vorbis",
		"ID3v2.4",
		"ID3v2.3",
		"ID3v2.2",
		"exif",
		"asf",
		"iTunes",
		"AIFF",
		"ID3v1"
	];
	/**
	* Provided to the parser to uodate the metadata result.
	* Responsible for triggering async updates
	*/
	var MetadataCollector = class {
		constructor(opts) {
			this.opts = opts;
			this.format = {
				tagTypes: [],
				trackInfo: []
			};
			this.native = {};
			this.common = {
				track: {
					no: null,
					of: null
				},
				disk: {
					no: null,
					of: null
				},
				movementIndex: {}
			};
			this.quality = { warnings: [] };
			/**
			* Keeps track of origin priority for each mapped id
			*/
			this.commonOrigin = {};
			/**
			* Maps a tag type to a priority
			*/
			this.originPriority = {};
			this.tagMapper = new CombinedTagMapper_1.CombinedTagMapper();
			let priority = 1;
			for (const tagType of TagPriority) this.originPriority[tagType] = priority++;
			this.originPriority.artificial = 500;
			this.originPriority.id3v1 = 600;
		}
		/**
		* @returns {boolean} true if one or more tags have been found
		*/
		hasAny() {
			return Object.keys(this.native).length > 0;
		}
		addStreamInfo(streamInfo) {
			debug(`streamInfo: type=${type_1.TrackType[streamInfo.type]}, codec=${streamInfo.codecName}`);
			this.format.trackInfo.push(streamInfo);
		}
		setFormat(key, value) {
			debug(`format: ${key} = ${value}`);
			this.format[key] = value;
			if (this.opts.observer) this.opts.observer({
				metadata: this,
				tag: {
					type: "format",
					id: key,
					value
				}
			});
		}
		addTag(tagType, tagId, value) {
			debug(`tag ${tagType}.${tagId} = ${value}`);
			if (!this.native[tagType]) {
				this.format.tagTypes.push(tagType);
				this.native[tagType] = [];
			}
			this.native[tagType].push({
				id: tagId,
				value
			});
			this.toCommon(tagType, tagId, value);
		}
		addWarning(warning) {
			this.quality.warnings.push({ message: warning });
		}
		postMap(tagType, tag) {
			switch (tag.id) {
				case "artist":
					if (this.commonOrigin.artist === this.originPriority[tagType]) return this.postMap("artificial", {
						id: "artists",
						value: tag.value
					});
					if (!this.common.artists) this.setGenericTag("artificial", {
						id: "artists",
						value: tag.value
					});
					break;
				case "artists":
					if (!this.common.artist || this.commonOrigin.artist === this.originPriority.artificial) {
						if (!this.common.artists || this.common.artists.indexOf(tag.value) === -1) {
							const artistTag = {
								id: "artist",
								value: joinArtists((this.common.artists || []).concat([tag.value]))
							};
							this.setGenericTag("artificial", artistTag);
						}
					}
					break;
				case "picture":
					this.postFixPicture(tag.value).then((picture) => {
						if (picture !== null) {
							tag.value = picture;
							this.setGenericTag(tagType, tag);
						}
					});
					return;
				case "totaltracks":
					this.common.track.of = GenericTagMapper_1.CommonTagMapper.toIntOrNull(tag.value);
					return;
				case "totaldiscs":
					this.common.disk.of = GenericTagMapper_1.CommonTagMapper.toIntOrNull(tag.value);
					return;
				case "movementTotal":
					this.common.movementIndex.of = GenericTagMapper_1.CommonTagMapper.toIntOrNull(tag.value);
					return;
				case "track":
				case "disk":
				case "movementIndex":
					const of = this.common[tag.id].of;
					this.common[tag.id] = GenericTagMapper_1.CommonTagMapper.normalizeTrack(tag.value);
					this.common[tag.id].of = of != null ? of : this.common[tag.id].of;
					return;
				case "bpm":
				case "year":
				case "originalyear":
					tag.value = parseInt(tag.value, 10);
					break;
				case "date":
					const year = parseInt(tag.value.substr(0, 4), 10);
					if (!isNaN(year)) this.common.year = year;
					break;
				case "discogs_label_id":
				case "discogs_release_id":
				case "discogs_master_release_id":
				case "discogs_artist_id":
				case "discogs_votes":
					tag.value = typeof tag.value === "string" ? parseInt(tag.value, 10) : tag.value;
					break;
				case "replaygain_track_gain":
				case "replaygain_track_peak":
				case "replaygain_album_gain":
				case "replaygain_album_peak":
					tag.value = (0, Util_1.toRatio)(tag.value);
					break;
				case "replaygain_track_minmax":
					tag.value = tag.value.split(",").map((v) => parseInt(v, 10));
					break;
				case "replaygain_undo":
					const minMix = tag.value.split(",").map((v) => parseInt(v, 10));
					tag.value = {
						leftChannel: minMix[0],
						rightChannel: minMix[1]
					};
					break;
				case "gapless":
				case "compilation":
				case "podcast":
				case "showMovement":
					tag.value = tag.value === "1" || tag.value === 1;
					break;
				case "isrc":
					if (this.common[tag.id] && this.common[tag.id].indexOf(tag.value) !== -1) return;
					break;
				default:
			}
			if (tag.value !== null) this.setGenericTag(tagType, tag);
		}
		/**
		* Convert native tags to common tags
		* @returns {IAudioMetadata} Native + common tags
		*/
		toCommonMetadata() {
			return {
				format: this.format,
				native: this.native,
				quality: this.quality,
				common: this.common
			};
		}
		/**
		* Fix some common issues with picture object
		* @param picture Picture
		*/
		async postFixPicture(picture) {
			if (picture.data && picture.data.length > 0) {
				if (!picture.format) {
					const fileType = await FileType.fromBuffer(picture.data);
					if (fileType) picture.format = fileType.mime;
					else return null;
				}
				picture.format = picture.format.toLocaleLowerCase();
				switch (picture.format) {
					case "image/jpg": picture.format = "image/jpeg";
				}
				return picture;
			}
			this.addWarning(`Empty picture tag found`);
			return null;
		}
		/**
		* Convert native tag to common tags
		*/
		toCommon(tagType, tagId, value) {
			const tag = {
				id: tagId,
				value
			};
			const genericTag = this.tagMapper.mapTag(tagType, tag, this);
			if (genericTag) this.postMap(tagType, genericTag);
		}
		/**
		* Set generic tag
		*/
		setGenericTag(tagType, tag) {
			debug(`common.${tag.id} = ${tag.value}`);
			const prio0 = this.commonOrigin[tag.id] || 1e3;
			const prio1 = this.originPriority[tagType];
			if ((0, GenericTagTypes_1.isSingleton)(tag.id)) if (prio1 <= prio0) {
				this.common[tag.id] = tag.value;
				this.commonOrigin[tag.id] = prio1;
			} else return debug(`Ignore native tag (singleton): ${tagType}.${tag.id} = ${tag.value}`);
			else if (prio1 === prio0) if (!(0, GenericTagTypes_1.isUnique)(tag.id) || this.common[tag.id].indexOf(tag.value) === -1) this.common[tag.id].push(tag.value);
			else debug(`Ignore duplicate value: ${tagType}.${tag.id} = ${tag.value}`);
			else if (prio1 < prio0) {
				this.common[tag.id] = [tag.value];
				this.commonOrigin[tag.id] = prio1;
			} else return debug(`Ignore native tag (list): ${tagType}.${tag.id} = ${tag.value}`);
			if (this.opts.observer) this.opts.observer({
				metadata: this,
				tag: {
					type: "common",
					id: tag.id,
					value: tag.value
				}
			});
		}
	};
	exports.MetadataCollector = MetadataCollector;
	function joinArtists(artists) {
		if (artists.length > 2) return artists.slice(0, artists.length - 1).join(", ") + " & " + artists[artists.length - 1];
		return artists.join(" & ");
	}
	exports.joinArtists = joinArtists;
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v2/ID3v2Token.js
var require_ID3v2Token = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.TextEncodingToken = exports.ExtendedHeader = exports.ID3v2Header = exports.UINT32SYNCSAFE = exports.AttachedPictureType = void 0;
	var Token = require_lib$2();
	var util = require_Util();
	(function(AttachedPictureType) {
		AttachedPictureType[AttachedPictureType["Other"] = 0] = "Other";
		AttachedPictureType[AttachedPictureType["32x32 pixels 'file icon' (PNG only)"] = 1] = "32x32 pixels 'file icon' (PNG only)";
		AttachedPictureType[AttachedPictureType["Other file icon"] = 2] = "Other file icon";
		AttachedPictureType[AttachedPictureType["Cover (front)"] = 3] = "Cover (front)";
		AttachedPictureType[AttachedPictureType["Cover (back)"] = 4] = "Cover (back)";
		AttachedPictureType[AttachedPictureType["Leaflet page"] = 5] = "Leaflet page";
		AttachedPictureType[AttachedPictureType["Media (e.g. label side of CD)"] = 6] = "Media (e.g. label side of CD)";
		AttachedPictureType[AttachedPictureType["Lead artist/lead performer/soloist"] = 7] = "Lead artist/lead performer/soloist";
		AttachedPictureType[AttachedPictureType["Artist/performer"] = 8] = "Artist/performer";
		AttachedPictureType[AttachedPictureType["Conductor"] = 9] = "Conductor";
		AttachedPictureType[AttachedPictureType["Band/Orchestra"] = 10] = "Band/Orchestra";
		AttachedPictureType[AttachedPictureType["Composer"] = 11] = "Composer";
		AttachedPictureType[AttachedPictureType["Lyricist/text writer"] = 12] = "Lyricist/text writer";
		AttachedPictureType[AttachedPictureType["Recording Location"] = 13] = "Recording Location";
		AttachedPictureType[AttachedPictureType["During recording"] = 14] = "During recording";
		AttachedPictureType[AttachedPictureType["During performance"] = 15] = "During performance";
		AttachedPictureType[AttachedPictureType["Movie/video screen capture"] = 16] = "Movie/video screen capture";
		AttachedPictureType[AttachedPictureType["A bright coloured fish"] = 17] = "A bright coloured fish";
		AttachedPictureType[AttachedPictureType["Illustration"] = 18] = "Illustration";
		AttachedPictureType[AttachedPictureType["Band/artist logotype"] = 19] = "Band/artist logotype";
		AttachedPictureType[AttachedPictureType["Publisher/Studio logotype"] = 20] = "Publisher/Studio logotype";
	})(exports.AttachedPictureType || (exports.AttachedPictureType = {}));
	/**
	* 28 bits (representing up to 256MB) integer, the msb is 0 to avoid 'false syncsignals'.
	* 4 * %0xxxxxxx
	*/
	exports.UINT32SYNCSAFE = {
		get: (buf, off) => {
			return buf[off + 3] & 127 | buf[off + 2] << 7 | buf[off + 1] << 14 | buf[off] << 21;
		},
		len: 4
	};
	/**
	* ID3v2 header
	* Ref: http://id3.org/id3v2.3.0#ID3v2_header
	* ToDo
	*/
	exports.ID3v2Header = {
		len: 10,
		get: (buf, off) => {
			return {
				fileIdentifier: new Token.StringType(3, "ascii").get(buf, off),
				version: {
					major: Token.INT8.get(buf, off + 3),
					revision: Token.INT8.get(buf, off + 4)
				},
				flags: {
					unsynchronisation: util.getBit(buf, off + 5, 7),
					isExtendedHeader: util.getBit(buf, off + 5, 6),
					expIndicator: util.getBit(buf, off + 5, 5),
					footer: util.getBit(buf, off + 5, 4)
				},
				size: exports.UINT32SYNCSAFE.get(buf, off + 6)
			};
		}
	};
	exports.ExtendedHeader = {
		len: 10,
		get: (buf, off) => {
			return {
				size: Token.UINT32_BE.get(buf, off),
				extendedFlags: Token.UINT16_BE.get(buf, off + 4),
				sizeOfPadding: Token.UINT32_BE.get(buf, off + 6),
				crcDataPresent: util.getBit(buf, off + 4, 31)
			};
		}
	};
	exports.TextEncodingToken = {
		len: 1,
		get: (uint8Array, off) => {
			switch (uint8Array[off]) {
				case 0: return { encoding: "latin1" };
				case 1: return {
					encoding: "utf16le",
					bom: true
				};
				case 2: return {
					encoding: "utf16le",
					bom: false
				};
				case 3: return {
					encoding: "utf8",
					bom: false
				};
				default: return {
					encoding: "utf8",
					bom: false
				};
			}
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/common/BasicParser.js
var require_BasicParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.BasicParser = void 0;
	var BasicParser = class {
		/**
		* Initialize parser with output (metadata), input (tokenizer) & parsing options (options).
		* @param {INativeMetadataCollector} metadata Output
		* @param {ITokenizer} tokenizer Input
		* @param {IOptions} options Parsing options
		*/
		init(metadata, tokenizer, options) {
			this.metadata = metadata;
			this.tokenizer = tokenizer;
			this.options = options;
			return this;
		}
	};
	exports.BasicParser = BasicParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/FourCC.js
var require_FourCC = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.FourCcToken = void 0;
	var util = require_Util();
	var validFourCC = /^[\x21-\x7e©][\x20-\x7e\x00()]{3}/;
	/**
	* Token for read FourCC
	* Ref: https://en.wikipedia.org/wiki/FourCC
	*/
	exports.FourCcToken = {
		len: 4,
		get: (buf, off) => {
			const id = buf.toString("binary", off, off + exports.FourCcToken.len);
			if (!id.match(validFourCC)) throw new Error(`FourCC contains invalid characters: ${util.a2hex(id)} "${id}"`);
			return id;
		},
		put: (buffer, offset, id) => {
			const str = Buffer.from(id, "binary");
			if (str.length !== 4) throw new Error("Invalid length");
			return str.copy(buffer, offset);
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/apev2/APEv2Token.js
var require_APEv2Token = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.isBitSet = exports.parseTagFlags = exports.TagField = exports.TagItemHeader = exports.TagFooter = exports.Header = exports.DescriptorParser = exports.DataType = void 0;
	var Token = require_lib$2();
	var FourCC_1 = require_FourCC();
	(function(DataType) {
		DataType[DataType["text_utf8"] = 0] = "text_utf8";
		DataType[DataType["binary"] = 1] = "binary";
		DataType[DataType["external_info"] = 2] = "external_info";
		DataType[DataType["reserved"] = 3] = "reserved";
	})(exports.DataType || (exports.DataType = {}));
	/**
	* APE_DESCRIPTOR: defines the sizes (and offsets) of all the pieces, as well as the MD5 checksum
	*/
	exports.DescriptorParser = {
		len: 52,
		get: (buf, off) => {
			return {
				ID: FourCC_1.FourCcToken.get(buf, off),
				version: Token.UINT32_LE.get(buf, off + 4) / 1e3,
				descriptorBytes: Token.UINT32_LE.get(buf, off + 8),
				headerBytes: Token.UINT32_LE.get(buf, off + 12),
				seekTableBytes: Token.UINT32_LE.get(buf, off + 16),
				headerDataBytes: Token.UINT32_LE.get(buf, off + 20),
				apeFrameDataBytes: Token.UINT32_LE.get(buf, off + 24),
				apeFrameDataBytesHigh: Token.UINT32_LE.get(buf, off + 28),
				terminatingDataBytes: Token.UINT32_LE.get(buf, off + 32),
				fileMD5: new Token.Uint8ArrayType(16).get(buf, off + 36)
			};
		}
	};
	/**
	* APE_HEADER: describes all of the necessary information about the APE file
	*/
	exports.Header = {
		len: 24,
		get: (buf, off) => {
			return {
				compressionLevel: Token.UINT16_LE.get(buf, off),
				formatFlags: Token.UINT16_LE.get(buf, off + 2),
				blocksPerFrame: Token.UINT32_LE.get(buf, off + 4),
				finalFrameBlocks: Token.UINT32_LE.get(buf, off + 8),
				totalFrames: Token.UINT32_LE.get(buf, off + 12),
				bitsPerSample: Token.UINT16_LE.get(buf, off + 16),
				channel: Token.UINT16_LE.get(buf, off + 18),
				sampleRate: Token.UINT32_LE.get(buf, off + 20)
			};
		}
	};
	/**
	* APE Tag Header/Footer Version 2.0
	* TAG: describes all the properties of the file [optional]
	*/
	exports.TagFooter = {
		len: 32,
		get: (buf, off) => {
			return {
				ID: new Token.StringType(8, "ascii").get(buf, off),
				version: Token.UINT32_LE.get(buf, off + 8),
				size: Token.UINT32_LE.get(buf, off + 12),
				fields: Token.UINT32_LE.get(buf, off + 16),
				flags: parseTagFlags(Token.UINT32_LE.get(buf, off + 20))
			};
		}
	};
	/**
	* APE Tag v2.0 Item Header
	*/
	exports.TagItemHeader = {
		len: 8,
		get: (buf, off) => {
			return {
				size: Token.UINT32_LE.get(buf, off),
				flags: parseTagFlags(Token.UINT32_LE.get(buf, off + 4))
			};
		}
	};
	var TagField = (footer) => {
		return new Token.Uint8ArrayType(footer.size - exports.TagFooter.len);
	};
	exports.TagField = TagField;
	function parseTagFlags(flags) {
		return {
			containsHeader: isBitSet(flags, 31),
			containsFooter: isBitSet(flags, 30),
			isHeader: isBitSet(flags, 31),
			readOnly: isBitSet(flags, 0),
			dataType: (flags & 6) >> 1
		};
	}
	exports.parseTagFlags = parseTagFlags;
	/**
	* @param num {number}
	* @param bit 0 is least significant bit (LSB)
	* @return {boolean} true if bit is 1; otherwise false
	*/
	function isBitSet(num, bit) {
		return (num & 1 << bit) !== 0;
	}
	exports.isBitSet = isBitSet;
}));
//#endregion
//#region node_modules/music-metadata/lib/apev2/APEv2Parser.js
var require_APEv2Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.APEv2Parser = void 0;
	var debug_1 = require_browser$3();
	var strtok3 = require_core$2();
	var token_types_1 = require_lib$2();
	var util = require_Util();
	var BasicParser_1 = require_BasicParser();
	var APEv2Token_1 = require_APEv2Token();
	var debug = (0, debug_1.default)("music-metadata:parser:APEv2");
	var tagFormat = "APEv2";
	var preamble = "APETAGEX";
	exports.APEv2Parser = class APEv2Parser extends BasicParser_1.BasicParser {
		constructor() {
			super(...arguments);
			this.ape = {};
		}
		static tryParseApeHeader(metadata, tokenizer, options) {
			const apeParser = new APEv2Parser();
			apeParser.init(metadata, tokenizer, options);
			return apeParser.tryParseApeHeader();
		}
		/**
		* Calculate the media file duration
		* @param ah ApeHeader
		* @return {number} duration in seconds
		*/
		static calculateDuration(ah) {
			let duration = ah.totalFrames > 1 ? ah.blocksPerFrame * (ah.totalFrames - 1) : 0;
			duration += ah.finalFrameBlocks;
			return duration / ah.sampleRate;
		}
		/**
		* Calculates the APEv1 / APEv2 first field offset
		* @param reader
		* @param offset
		*/
		static async findApeFooterOffset(reader, offset) {
			const apeBuf = Buffer.alloc(APEv2Token_1.TagFooter.len);
			await reader.randomRead(apeBuf, 0, APEv2Token_1.TagFooter.len, offset - APEv2Token_1.TagFooter.len);
			const tagFooter = APEv2Token_1.TagFooter.get(apeBuf, 0);
			if (tagFooter.ID === "APETAGEX") {
				debug(`APE footer header at offset=${offset}`);
				return {
					footer: tagFooter,
					offset: offset - tagFooter.size
				};
			}
		}
		static parseTagFooter(metadata, buffer, options) {
			const footer = APEv2Token_1.TagFooter.get(buffer, buffer.length - APEv2Token_1.TagFooter.len);
			if (footer.ID !== preamble) throw new Error("Unexpected APEv2 Footer ID preamble value.");
			strtok3.fromBuffer(buffer);
			const apeParser = new APEv2Parser();
			apeParser.init(metadata, strtok3.fromBuffer(buffer), options);
			return apeParser.parseTags(footer);
		}
		/**
		* Parse APEv1 / APEv2 header if header signature found
		*/
		async tryParseApeHeader() {
			if (this.tokenizer.fileInfo.size && this.tokenizer.fileInfo.size - this.tokenizer.position < APEv2Token_1.TagFooter.len) {
				debug(`No APEv2 header found, end-of-file reached`);
				return;
			}
			const footer = await this.tokenizer.peekToken(APEv2Token_1.TagFooter);
			if (footer.ID === preamble) {
				await this.tokenizer.ignore(APEv2Token_1.TagFooter.len);
				return this.parseTags(footer);
			} else {
				debug(`APEv2 header not found at offset=${this.tokenizer.position}`);
				if (this.tokenizer.fileInfo.size) {
					const remaining = this.tokenizer.fileInfo.size - this.tokenizer.position;
					const buffer = Buffer.alloc(remaining);
					await this.tokenizer.readBuffer(buffer);
					return APEv2Parser.parseTagFooter(this.metadata, buffer, this.options);
				}
			}
		}
		async parse() {
			const descriptor = await this.tokenizer.readToken(APEv2Token_1.DescriptorParser);
			if (descriptor.ID !== "MAC ") throw new Error("Unexpected descriptor ID");
			this.ape.descriptor = descriptor;
			const lenExp = descriptor.descriptorBytes - APEv2Token_1.DescriptorParser.len;
			const header = await (lenExp > 0 ? this.parseDescriptorExpansion(lenExp) : this.parseHeader());
			await this.tokenizer.ignore(header.forwardBytes);
			return this.tryParseApeHeader();
		}
		async parseTags(footer) {
			const keyBuffer = Buffer.alloc(256);
			let bytesRemaining = footer.size - APEv2Token_1.TagFooter.len;
			debug(`Parse APE tags at offset=${this.tokenizer.position}, size=${bytesRemaining}`);
			for (let i = 0; i < footer.fields; i++) {
				if (bytesRemaining < APEv2Token_1.TagItemHeader.len) {
					this.metadata.addWarning(`APEv2 Tag-header: ${footer.fields - i} items remaining, but no more tag data to read.`);
					break;
				}
				const tagItemHeader = await this.tokenizer.readToken(APEv2Token_1.TagItemHeader);
				bytesRemaining -= APEv2Token_1.TagItemHeader.len + tagItemHeader.size;
				await this.tokenizer.peekBuffer(keyBuffer, { length: Math.min(keyBuffer.length, bytesRemaining) });
				let zero = util.findZero(keyBuffer, 0, keyBuffer.length);
				const key = await this.tokenizer.readToken(new token_types_1.StringType(zero, "ascii"));
				await this.tokenizer.ignore(1);
				bytesRemaining -= key.length + 1;
				switch (tagItemHeader.flags.dataType) {
					case APEv2Token_1.DataType.text_utf8: {
						const values = (await this.tokenizer.readToken(new token_types_1.StringType(tagItemHeader.size, "utf8"))).split(/\x00/g);
						for (const val of values) this.metadata.addTag(tagFormat, key, val);
						break;
					}
					case APEv2Token_1.DataType.binary:
						if (this.options.skipCovers) await this.tokenizer.ignore(tagItemHeader.size);
						else {
							const picData = Buffer.alloc(tagItemHeader.size);
							await this.tokenizer.readBuffer(picData);
							zero = util.findZero(picData, 0, picData.length);
							const description = picData.toString("utf8", 0, zero);
							const data = Buffer.from(picData.slice(zero + 1));
							this.metadata.addTag(tagFormat, key, {
								description,
								data
							});
						}
						break;
					case APEv2Token_1.DataType.external_info:
						debug(`Ignore external info ${key}`);
						await this.tokenizer.ignore(tagItemHeader.size);
						break;
					case APEv2Token_1.DataType.reserved:
						debug(`Ignore external info ${key}`);
						this.metadata.addWarning(`APEv2 header declares a reserved datatype for "${key}"`);
						await this.tokenizer.ignore(tagItemHeader.size);
						break;
				}
			}
		}
		async parseDescriptorExpansion(lenExp) {
			await this.tokenizer.ignore(lenExp);
			return this.parseHeader();
		}
		async parseHeader() {
			const header = await this.tokenizer.readToken(APEv2Token_1.Header);
			this.metadata.setFormat("lossless", true);
			this.metadata.setFormat("container", "Monkey's Audio");
			this.metadata.setFormat("bitsPerSample", header.bitsPerSample);
			this.metadata.setFormat("sampleRate", header.sampleRate);
			this.metadata.setFormat("numberOfChannels", header.channel);
			this.metadata.setFormat("duration", APEv2Parser.calculateDuration(header));
			return { forwardBytes: this.ape.descriptor.seekTableBytes + this.ape.descriptor.headerDataBytes + this.ape.descriptor.apeFrameDataBytes + this.ape.descriptor.terminatingDataBytes };
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v1/ID3v1Parser.js
var require_ID3v1Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.hasID3v1Header = exports.ID3v1Parser = exports.Genres = void 0;
	var debug_1 = require_browser$3();
	var token_types_1 = require_lib$2();
	var util = require_Util();
	var BasicParser_1 = require_BasicParser();
	var APEv2Parser_1 = require_APEv2Parser();
	var debug = (0, debug_1.default)("music-metadata:parser:ID3v1");
	/**
	* ID3v1 Genre mappings
	* Ref: https://de.wikipedia.org/wiki/Liste_der_ID3v1-Genres
	*/
	exports.Genres = [
		"Blues",
		"Classic Rock",
		"Country",
		"Dance",
		"Disco",
		"Funk",
		"Grunge",
		"Hip-Hop",
		"Jazz",
		"Metal",
		"New Age",
		"Oldies",
		"Other",
		"Pop",
		"R&B",
		"Rap",
		"Reggae",
		"Rock",
		"Techno",
		"Industrial",
		"Alternative",
		"Ska",
		"Death Metal",
		"Pranks",
		"Soundtrack",
		"Euro-Techno",
		"Ambient",
		"Trip-Hop",
		"Vocal",
		"Jazz+Funk",
		"Fusion",
		"Trance",
		"Classical",
		"Instrumental",
		"Acid",
		"House",
		"Game",
		"Sound Clip",
		"Gospel",
		"Noise",
		"Alt. Rock",
		"Bass",
		"Soul",
		"Punk",
		"Space",
		"Meditative",
		"Instrumental Pop",
		"Instrumental Rock",
		"Ethnic",
		"Gothic",
		"Darkwave",
		"Techno-Industrial",
		"Electronic",
		"Pop-Folk",
		"Eurodance",
		"Dream",
		"Southern Rock",
		"Comedy",
		"Cult",
		"Gangsta Rap",
		"Top 40",
		"Christian Rap",
		"Pop/Funk",
		"Jungle",
		"Native American",
		"Cabaret",
		"New Wave",
		"Psychedelic",
		"Rave",
		"Showtunes",
		"Trailer",
		"Lo-Fi",
		"Tribal",
		"Acid Punk",
		"Acid Jazz",
		"Polka",
		"Retro",
		"Musical",
		"Rock & Roll",
		"Hard Rock",
		"Folk",
		"Folk/Rock",
		"National Folk",
		"Swing",
		"Fast-Fusion",
		"Bebob",
		"Latin",
		"Revival",
		"Celtic",
		"Bluegrass",
		"Avantgarde",
		"Gothic Rock",
		"Progressive Rock",
		"Psychedelic Rock",
		"Symphonic Rock",
		"Slow Rock",
		"Big Band",
		"Chorus",
		"Easy Listening",
		"Acoustic",
		"Humour",
		"Speech",
		"Chanson",
		"Opera",
		"Chamber Music",
		"Sonata",
		"Symphony",
		"Booty Bass",
		"Primus",
		"Porn Groove",
		"Satire",
		"Slow Jam",
		"Club",
		"Tango",
		"Samba",
		"Folklore",
		"Ballad",
		"Power Ballad",
		"Rhythmic Soul",
		"Freestyle",
		"Duet",
		"Punk Rock",
		"Drum Solo",
		"A Cappella",
		"Euro-House",
		"Dance Hall",
		"Goa",
		"Drum & Bass",
		"Club-House",
		"Hardcore",
		"Terror",
		"Indie",
		"BritPop",
		"Negerpunk",
		"Polsk Punk",
		"Beat",
		"Christian Gangsta Rap",
		"Heavy Metal",
		"Black Metal",
		"Crossover",
		"Contemporary Christian",
		"Christian Rock",
		"Merengue",
		"Salsa",
		"Thrash Metal",
		"Anime",
		"JPop",
		"Synthpop",
		"Abstract",
		"Art Rock",
		"Baroque",
		"Bhangra",
		"Big Beat",
		"Breakbeat",
		"Chillout",
		"Downtempo",
		"Dub",
		"EBM",
		"Eclectic",
		"Electro",
		"Electroclash",
		"Emo",
		"Experimental",
		"Garage",
		"Global",
		"IDM",
		"Illbient",
		"Industro-Goth",
		"Jam Band",
		"Krautrock",
		"Leftfield",
		"Lounge",
		"Math Rock",
		"New Romantic",
		"Nu-Breakz",
		"Post-Punk",
		"Post-Rock",
		"Psytrance",
		"Shoegaze",
		"Space Rock",
		"Trop Rock",
		"World Music",
		"Neoclassical",
		"Audiobook",
		"Audio Theatre",
		"Neue Deutsche Welle",
		"Podcast",
		"Indie Rock",
		"G-Funk",
		"Dubstep",
		"Garage Rock",
		"Psybient"
	];
	/**
	* Spec: http://id3.org/ID3v1
	* Wiki: https://en.wikipedia.org/wiki/ID3
	*/
	var Iid3v1Token = {
		len: 128,
		/**
		* @param buf Buffer possibly holding the 128 bytes ID3v1.1 metadata header
		* @param off Offset in buffer in bytes
		* @returns ID3v1.1 header if first 3 bytes equals 'TAG', otherwise null is returned
		*/
		get: (buf, off) => {
			const header = new Id3v1StringType(3).get(buf, off);
			return header === "TAG" ? {
				header,
				title: new Id3v1StringType(30).get(buf, off + 3),
				artist: new Id3v1StringType(30).get(buf, off + 33),
				album: new Id3v1StringType(30).get(buf, off + 63),
				year: new Id3v1StringType(4).get(buf, off + 93),
				comment: new Id3v1StringType(28).get(buf, off + 97),
				zeroByte: token_types_1.UINT8.get(buf, off + 127),
				track: token_types_1.UINT8.get(buf, off + 126),
				genre: token_types_1.UINT8.get(buf, off + 127)
			} : null;
		}
	};
	var Id3v1StringType = class extends token_types_1.StringType {
		constructor(len) {
			super(len, "binary");
		}
		get(buf, off) {
			let value = super.get(buf, off);
			value = util.trimRightNull(value);
			value = value.trim();
			return value.length > 0 ? value : void 0;
		}
	};
	exports.ID3v1Parser = class ID3v1Parser extends BasicParser_1.BasicParser {
		static getGenre(genreIndex) {
			if (genreIndex < exports.Genres.length) return exports.Genres[genreIndex];
		}
		async parse() {
			if (!this.tokenizer.fileInfo.size) {
				debug("Skip checking for ID3v1 because the file-size is unknown");
				return;
			}
			if (this.options.apeHeader) {
				this.tokenizer.ignore(this.options.apeHeader.offset - this.tokenizer.position);
				const apeParser = new APEv2Parser_1.APEv2Parser();
				apeParser.init(this.metadata, this.tokenizer, this.options);
				await apeParser.parseTags(this.options.apeHeader.footer);
			}
			const offset = this.tokenizer.fileInfo.size - Iid3v1Token.len;
			if (this.tokenizer.position > offset) {
				debug("Already consumed the last 128 bytes");
				return;
			}
			const header = await this.tokenizer.readToken(Iid3v1Token, offset);
			if (header) {
				debug("ID3v1 header found at: pos=%s", this.tokenizer.fileInfo.size - Iid3v1Token.len);
				for (const id of [
					"title",
					"artist",
					"album",
					"comment",
					"track",
					"year"
				]) if (header[id] && header[id] !== "") this.addTag(id, header[id]);
				const genre = ID3v1Parser.getGenre(header.genre);
				if (genre) this.addTag("genre", genre);
			} else debug("ID3v1 header not found at: pos=%s", this.tokenizer.fileInfo.size - Iid3v1Token.len);
		}
		addTag(id, value) {
			this.metadata.addTag("ID3v1", id, value);
		}
	};
	async function hasID3v1Header(reader) {
		if (reader.fileSize >= 128) {
			const tag = Buffer.alloc(3);
			await reader.randomRead(tag, 0, tag.length, reader.fileSize - 128);
			return tag.toString("binary") === "TAG";
		}
		return false;
	}
	exports.hasID3v1Header = hasID3v1Header;
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v2/FrameParser.js
var require_FrameParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.FrameParser = exports.parseGenre = void 0;
	var debug_1 = require_browser$3();
	var Token = require_lib$2();
	var util = require_Util();
	var ID3v2Token_1 = require_ID3v2Token();
	var ID3v1Parser_1 = require_ID3v1Parser();
	var debug = (0, debug_1.default)("music-metadata:id3v2:frame-parser");
	var defaultEnc = "latin1";
	function parseGenre(origVal) {
		const genres = [];
		let code;
		let word = "";
		for (const c of origVal) if (typeof code === "string") if (c === "(" && code === "") {
			word += "(";
			code = void 0;
		} else if (c === ")") {
			if (word !== "") {
				genres.push(word);
				word = "";
			}
			const genre = parseGenreCode(code);
			if (genre) genres.push(genre);
			code = void 0;
		} else code += c;
		else if (c === "(") code = "";
		else word += c;
		if (word) {
			if (genres.length === 0 && word.match(/^\d*$/)) word = ID3v1Parser_1.Genres[word];
			genres.push(word);
		}
		return genres;
	}
	exports.parseGenre = parseGenre;
	function parseGenreCode(code) {
		if (code === "RX") return "Remix";
		if (code === "CR") return "Cover";
		if (code.match(/^\d*$/)) return ID3v1Parser_1.Genres[code];
	}
	exports.FrameParser = class FrameParser {
		/**
		* Create id3v2 frame parser
		* @param major - Major version, e.g. (4) for  id3v2.4
		* @param warningCollector - Used to collect decode issue
		*/
		constructor(major, warningCollector) {
			this.major = major;
			this.warningCollector = warningCollector;
		}
		readData(uint8Array, type, includeCovers) {
			if (uint8Array.length === 0) {
				this.warningCollector.addWarning(`id3v2.${this.major} header has empty tag type=${type}`);
				return;
			}
			const { encoding, bom } = ID3v2Token_1.TextEncodingToken.get(uint8Array, 0);
			const length = uint8Array.length;
			let offset = 0;
			let output = [];
			const nullTerminatorLength = FrameParser.getNullTerminatorLength(encoding);
			let fzero;
			const out = {};
			debug(`Parsing tag type=${type}, encoding=${encoding}, bom=${bom}`);
			switch (type !== "TXXX" && type[0] === "T" ? "T*" : type) {
				case "T*":
				case "IPLS":
				case "MVIN":
				case "MVNM":
				case "PCS":
				case "PCST":
					let text;
					try {
						text = util.decodeString(uint8Array.slice(1), encoding).replace(/\x00+$/, "");
					} catch (error) {
						this.warningCollector.addWarning(`id3v2.${this.major} type=${type} header has invalid string value: ${error.message}`);
					}
					switch (type) {
						case "TMCL":
						case "TIPL":
						case "IPLS":
							output = this.splitValue(type, text);
							output = FrameParser.functionList(output);
							break;
						case "TRK":
						case "TRCK":
						case "TPOS":
							output = text;
							break;
						case "TCOM":
						case "TEXT":
						case "TOLY":
						case "TOPE":
						case "TPE1":
						case "TSRC":
							output = this.splitValue(type, text);
							break;
						case "TCO":
						case "TCON":
							output = this.splitValue(type, text).map((v) => parseGenre(v)).reduce((acc, val) => acc.concat(val), []);
							break;
						case "PCS":
						case "PCST":
							output = this.major >= 4 ? this.splitValue(type, text) : [text];
							output = Array.isArray(output) && output[0] === "" ? 1 : 0;
							break;
						default: output = this.major >= 4 ? this.splitValue(type, text) : [text];
					}
					break;
				case "TXXX":
					output = FrameParser.readIdentifierAndData(uint8Array, offset + 1, length, encoding);
					output = {
						description: output.id,
						text: this.splitValue(type, util.decodeString(output.data, encoding).replace(/\x00+$/, ""))
					};
					break;
				case "PIC":
				case "APIC":
					if (includeCovers) {
						const pic = {};
						offset += 1;
						switch (this.major) {
							case 2:
								pic.format = util.decodeString(uint8Array.slice(offset, offset + 3), "latin1");
								offset += 3;
								break;
							case 3:
							case 4:
								fzero = util.findZero(uint8Array, offset, length, defaultEnc);
								pic.format = util.decodeString(uint8Array.slice(offset, fzero), defaultEnc);
								offset = fzero + 1;
								break;
							default: throw new Error("Warning: unexpected major versionIndex: " + this.major);
						}
						pic.format = FrameParser.fixPictureMimeType(pic.format);
						pic.type = ID3v2Token_1.AttachedPictureType[uint8Array[offset]];
						offset += 1;
						fzero = util.findZero(uint8Array, offset, length, encoding);
						pic.description = util.decodeString(uint8Array.slice(offset, fzero), encoding);
						offset = fzero + nullTerminatorLength;
						pic.data = Buffer.from(uint8Array.slice(offset, length));
						output = pic;
					}
					break;
				case "CNT":
				case "PCNT":
					output = Token.UINT32_BE.get(uint8Array, 0);
					break;
				case "SYLT":
					offset += 7;
					output = [];
					while (offset < length) {
						const txt = uint8Array.slice(offset, offset = util.findZero(uint8Array, offset, length, encoding));
						offset += 5;
						output.push(util.decodeString(txt, encoding));
					}
					break;
				case "ULT":
				case "USLT":
				case "COM":
				case "COMM":
					offset += 1;
					out.language = util.decodeString(uint8Array.slice(offset, offset + 3), defaultEnc);
					offset += 3;
					fzero = util.findZero(uint8Array, offset, length, encoding);
					out.description = util.decodeString(uint8Array.slice(offset, fzero), encoding);
					offset = fzero + nullTerminatorLength;
					out.text = util.decodeString(uint8Array.slice(offset, length), encoding).replace(/\x00+$/, "");
					output = [out];
					break;
				case "UFID":
					output = FrameParser.readIdentifierAndData(uint8Array, offset, length, defaultEnc);
					output = {
						owner_identifier: output.id,
						identifier: output.data
					};
					break;
				case "PRIV":
					output = FrameParser.readIdentifierAndData(uint8Array, offset, length, defaultEnc);
					output = {
						owner_identifier: output.id,
						data: output.data
					};
					break;
				case "POPM":
					fzero = util.findZero(uint8Array, offset, length, defaultEnc);
					const email = util.decodeString(uint8Array.slice(offset, fzero), defaultEnc);
					offset = fzero + 1;
					const dataLen = length - offset;
					output = {
						email,
						rating: Token.UINT8.get(uint8Array, offset),
						counter: dataLen >= 5 ? Token.UINT32_BE.get(uint8Array, offset + 1) : void 0
					};
					break;
				case "GEOB": {
					fzero = util.findZero(uint8Array, offset + 1, length, encoding);
					const mimeType = util.decodeString(uint8Array.slice(offset + 1, fzero), defaultEnc);
					offset = fzero + 1;
					fzero = util.findZero(uint8Array, offset, length - offset, encoding);
					const filename = util.decodeString(uint8Array.slice(offset, fzero), defaultEnc);
					offset = fzero + 1;
					fzero = util.findZero(uint8Array, offset, length - offset, encoding);
					output = {
						type: mimeType,
						filename,
						description: util.decodeString(uint8Array.slice(offset, fzero), defaultEnc),
						data: uint8Array.slice(offset + 1, length)
					};
					break;
				}
				case "WCOM":
				case "WCOP":
				case "WOAF":
				case "WOAR":
				case "WOAS":
				case "WORS":
				case "WPAY":
				case "WPUB":
					output = util.decodeString(uint8Array.slice(offset, fzero), defaultEnc);
					break;
				case "WXXX": {
					fzero = util.findZero(uint8Array, offset + 1, length, encoding);
					const description = util.decodeString(uint8Array.slice(offset + 1, fzero), encoding);
					offset = fzero + (encoding === "utf16le" ? 2 : 1);
					output = {
						description,
						url: util.decodeString(uint8Array.slice(offset, length), defaultEnc)
					};
					break;
				}
				case "WFD":
				case "WFED":
					output = util.decodeString(uint8Array.slice(offset + 1, util.findZero(uint8Array, offset + 1, length, encoding)), encoding);
					break;
				case "MCDI":
					output = uint8Array.slice(0, length);
					break;
				default:
					debug("Warning: unsupported id3v2-tag-type: " + type);
					break;
			}
			return output;
		}
		static fixPictureMimeType(pictureType) {
			pictureType = pictureType.toLocaleLowerCase();
			switch (pictureType) {
				case "jpg": return "image/jpeg";
				case "png": return "image/png";
			}
			return pictureType;
		}
		/**
		* Converts TMCL (Musician credits list) or TIPL (Involved people list)
		* @param entries
		*/
		static functionList(entries) {
			const res = {};
			for (let i = 0; i + 1 < entries.length; i += 2) {
				const names = entries[i + 1].split(",");
				res[entries[i]] = res.hasOwnProperty(entries[i]) ? res[entries[i]].concat(names) : names;
			}
			return res;
		}
		/**
		* id3v2.4 defines that multiple T* values are separated by 0x00
		* id3v2.3 defines that TCOM, TEXT, TOLY, TOPE & TPE1 values are separated by /
		* @param tag - Tag name
		* @param text - Concatenated tag value
		* @returns Split tag value
		*/
		splitValue(tag, text) {
			let values;
			if (this.major < 4) {
				values = text.split(/\x00/g);
				if (values.length > 1) this.warningCollector.addWarning(`ID3v2.${this.major} ${tag} uses non standard null-separator.`);
				else values = text.split(/\//g);
			} else values = text.split(/\x00/g);
			return FrameParser.trimArray(values);
		}
		static trimArray(values) {
			return values.map((value) => value.replace(/\x00+$/, "").trim());
		}
		static readIdentifierAndData(uint8Array, offset, length, encoding) {
			const fzero = util.findZero(uint8Array, offset, length, encoding);
			const id = util.decodeString(uint8Array.slice(offset, fzero), encoding);
			offset = fzero + FrameParser.getNullTerminatorLength(encoding);
			return {
				id,
				data: uint8Array.slice(offset, length)
			};
		}
		static getNullTerminatorLength(enc) {
			return enc === "utf16le" ? 2 : 1;
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v2/ID3v2Parser.js
var require_ID3v2Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ID3v2Parser = void 0;
	var Token = require_lib$2();
	var util = require_Util();
	var FrameParser_1 = require_FrameParser();
	var ID3v2Token_1 = require_ID3v2Token();
	exports.ID3v2Parser = class ID3v2Parser {
		static removeUnsyncBytes(buffer) {
			let readI = 0;
			let writeI = 0;
			while (readI < buffer.length - 1) {
				if (readI !== writeI) buffer[writeI] = buffer[readI];
				readI += buffer[readI] === 255 && buffer[readI + 1] === 0 ? 2 : 1;
				writeI++;
			}
			if (readI < buffer.length) buffer[writeI++] = buffer[readI];
			return buffer.slice(0, writeI);
		}
		static getFrameHeaderLength(majorVer) {
			switch (majorVer) {
				case 2: return 6;
				case 3:
				case 4: return 10;
				default: throw new Error("header versionIndex is incorrect");
			}
		}
		static readFrameFlags(b) {
			return {
				status: {
					tag_alter_preservation: util.getBit(b, 0, 6),
					file_alter_preservation: util.getBit(b, 0, 5),
					read_only: util.getBit(b, 0, 4)
				},
				format: {
					grouping_identity: util.getBit(b, 1, 7),
					compression: util.getBit(b, 1, 3),
					encryption: util.getBit(b, 1, 2),
					unsynchronisation: util.getBit(b, 1, 1),
					data_length_indicator: util.getBit(b, 1, 0)
				}
			};
		}
		static readFrameData(uint8Array, frameHeader, majorVer, includeCovers, warningCollector) {
			const frameParser = new FrameParser_1.FrameParser(majorVer, warningCollector);
			switch (majorVer) {
				case 2: return frameParser.readData(uint8Array, frameHeader.id, includeCovers);
				case 3:
				case 4:
					if (frameHeader.flags.format.unsynchronisation) uint8Array = ID3v2Parser.removeUnsyncBytes(uint8Array);
					if (frameHeader.flags.format.data_length_indicator) uint8Array = uint8Array.slice(4, uint8Array.length);
					return frameParser.readData(uint8Array, frameHeader.id, includeCovers);
				default: throw new Error("Unexpected majorVer: " + majorVer);
			}
		}
		/**
		* Create a combined tag key, of tag & description
		* @param tag e.g.: COM
		* @param description e.g. iTunPGAP
		* @returns string e.g. COM:iTunPGAP
		*/
		static makeDescriptionTagName(tag, description) {
			return tag + (description ? ":" + description : "");
		}
		async parse(metadata, tokenizer, options) {
			this.tokenizer = tokenizer;
			this.metadata = metadata;
			this.options = options;
			const id3Header = await this.tokenizer.readToken(ID3v2Token_1.ID3v2Header);
			if (id3Header.fileIdentifier !== "ID3") throw new Error("expected ID3-header file-identifier 'ID3' was not found");
			this.id3Header = id3Header;
			this.headerType = "ID3v2." + id3Header.version.major;
			return id3Header.flags.isExtendedHeader ? this.parseExtendedHeader() : this.parseId3Data(id3Header.size);
		}
		async parseExtendedHeader() {
			const extendedHeader = await this.tokenizer.readToken(ID3v2Token_1.ExtendedHeader);
			const dataRemaining = extendedHeader.size - ID3v2Token_1.ExtendedHeader.len;
			return dataRemaining > 0 ? this.parseExtendedHeaderData(dataRemaining, extendedHeader.size) : this.parseId3Data(this.id3Header.size - extendedHeader.size);
		}
		async parseExtendedHeaderData(dataRemaining, extendedHeaderSize) {
			await this.tokenizer.ignore(dataRemaining);
			return this.parseId3Data(this.id3Header.size - extendedHeaderSize);
		}
		async parseId3Data(dataLen) {
			const uint8Array = await this.tokenizer.readToken(new Token.Uint8ArrayType(dataLen));
			for (const tag of this.parseMetadata(uint8Array)) if (tag.id === "TXXX") {
				if (tag.value) for (const text of tag.value.text) this.addTag(ID3v2Parser.makeDescriptionTagName(tag.id, tag.value.description), text);
			} else if (tag.id === "COM") for (const value of tag.value) this.addTag(ID3v2Parser.makeDescriptionTagName(tag.id, value.description), value.text);
			else if (tag.id === "COMM") for (const value of tag.value) this.addTag(ID3v2Parser.makeDescriptionTagName(tag.id, value.description), value);
			else if (Array.isArray(tag.value)) for (const value of tag.value) this.addTag(tag.id, value);
			else this.addTag(tag.id, tag.value);
		}
		addTag(id, value) {
			this.metadata.addTag(this.headerType, id, value);
		}
		parseMetadata(data) {
			let offset = 0;
			const tags = [];
			while (true) {
				if (offset === data.length) break;
				const frameHeaderLength = ID3v2Parser.getFrameHeaderLength(this.id3Header.version.major);
				if (offset + frameHeaderLength > data.length) {
					this.metadata.addWarning("Illegal ID3v2 tag length");
					break;
				}
				const frameHeaderBytes = data.slice(offset, offset += frameHeaderLength);
				const frameHeader = this.readFrameHeader(frameHeaderBytes, this.id3Header.version.major);
				const frameDataBytes = data.slice(offset, offset += frameHeader.length);
				const values = ID3v2Parser.readFrameData(frameDataBytes, frameHeader, this.id3Header.version.major, !this.options.skipCovers, this.metadata);
				if (values) tags.push({
					id: frameHeader.id,
					value: values
				});
			}
			return tags;
		}
		readFrameHeader(uint8Array, majorVer) {
			let header;
			switch (majorVer) {
				case 2:
					header = {
						id: Buffer.from(uint8Array.slice(0, 3)).toString("ascii"),
						length: Token.UINT24_BE.get(uint8Array, 3)
					};
					if (!header.id.match(/[A-Z0-9]{3}/g)) this.metadata.addWarning(`Invalid ID3v2.${this.id3Header.version.major} frame-header-ID: ${header.id}`);
					break;
				case 3:
				case 4:
					header = {
						id: Buffer.from(uint8Array.slice(0, 4)).toString("ascii"),
						length: (majorVer === 4 ? ID3v2Token_1.UINT32SYNCSAFE : Token.UINT32_BE).get(uint8Array, 4),
						flags: ID3v2Parser.readFrameFlags(uint8Array.slice(8, 10))
					};
					if (!header.id.match(/[A-Z0-9]{4}/g)) this.metadata.addWarning(`Invalid ID3v2.${this.id3Header.version.major} frame-header-ID: ${header.id}`);
					break;
				default: throw new Error("Unexpected majorVer: " + majorVer);
			}
			return header;
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/aiff/AiffToken.js
var require_AiffToken = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.Common = void 0;
	var Token = require_lib$2();
	var FourCC_1 = require_FourCC();
	var Common = class {
		constructor(header, isAifc) {
			this.isAifc = isAifc;
			const minimumChunkSize = isAifc ? 22 : 18;
			if (header.chunkSize < minimumChunkSize) throw new Error(`COMMON CHUNK size should always be at least ${minimumChunkSize}`);
			this.len = header.chunkSize;
		}
		get(buf, off) {
			const shift = buf.readUInt16BE(off + 8) - 16398;
			const baseSampleRate = buf.readUInt16BE(off + 8 + 2);
			const res = {
				numChannels: buf.readUInt16BE(off),
				numSampleFrames: buf.readUInt32BE(off + 2),
				sampleSize: buf.readUInt16BE(off + 6),
				sampleRate: shift < 0 ? baseSampleRate >> Math.abs(shift) : baseSampleRate << shift
			};
			if (this.isAifc) {
				res.compressionType = FourCC_1.FourCcToken.get(buf, off + 18);
				if (this.len > 22) {
					const strLen = buf.readInt8(off + 22);
					if (strLen > 0) {
						const padding = (strLen + 1) % 2;
						if (23 + strLen + padding === this.len) res.compressionName = new Token.StringType(strLen, "binary").get(buf, off + 23);
						else throw new Error("Illegal pstring length");
					} else res.compressionName = void 0;
				}
			} else res.compressionName = "PCM";
			return res;
		}
	};
	exports.Common = Common;
}));
//#endregion
//#region node_modules/music-metadata/lib/iff/index.js
var require_iff = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.Header = void 0;
	var Token = require_lib$2();
	var FourCC_1 = require_FourCC();
	/**
	* Common AIFF chunk header
	*/
	exports.Header = {
		len: 8,
		get: (buf, off) => {
			return {
				chunkID: FourCC_1.FourCcToken.get(buf, off),
				chunkSize: Number(BigInt(Token.UINT32_BE.get(buf, off + 4)))
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/aiff/AiffParser.js
var require_AiffParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AIFFParser = void 0;
	var Token = require_lib$2();
	var debug_1 = require_browser$3();
	var strtok3 = require_core$2();
	var ID3v2Parser_1 = require_ID3v2Parser();
	var FourCC_1 = require_FourCC();
	var BasicParser_1 = require_BasicParser();
	var AiffToken = require_AiffToken();
	var iff = require_iff();
	var debug = (0, debug_1.default)("music-metadata:parser:aiff");
	var compressionTypes = {
		NONE: "not compressed	PCM	Apple Computer",
		sowt: "PCM (byte swapped)",
		fl32: "32-bit floating point IEEE 32-bit float",
		fl64: "64-bit floating point IEEE 64-bit float	Apple Computer",
		alaw: "ALaw 2:1	8-bit ITU-T G.711 A-law",
		ulaw: "µLaw 2:1	8-bit ITU-T G.711 µ-law	Apple Computer",
		ULAW: "CCITT G.711 u-law 8-bit ITU-T G.711 µ-law",
		ALAW: "CCITT G.711 A-law 8-bit ITU-T G.711 A-law",
		FL32: "Float 32	IEEE 32-bit float "
	};
	/**
	* AIFF - Audio Interchange File Format
	*
	* Ref:
	* - http://www-mmsp.ece.mcgill.ca/Documents/AudioFormats/AIFF/AIFF.html
	* - http://www-mmsp.ece.mcgill.ca/Documents/AudioFormats/AIFF/Docs/AIFF-1.3.pdf
	*/
	var AIFFParser = class extends BasicParser_1.BasicParser {
		async parse() {
			if ((await this.tokenizer.readToken(iff.Header)).chunkID !== "FORM") throw new Error("Invalid Chunk-ID, expected 'FORM'");
			const type = await this.tokenizer.readToken(FourCC_1.FourCcToken);
			switch (type) {
				case "AIFF":
					this.metadata.setFormat("container", type);
					this.isCompressed = false;
					break;
				case "AIFC":
					this.metadata.setFormat("container", "AIFF-C");
					this.isCompressed = true;
					break;
				default: throw Error("Unsupported AIFF type: " + type);
			}
			this.metadata.setFormat("lossless", !this.isCompressed);
			try {
				while (!this.tokenizer.fileInfo.size || this.tokenizer.fileInfo.size - this.tokenizer.position >= iff.Header.len) {
					debug("Reading AIFF chunk at offset=" + this.tokenizer.position);
					const chunkHeader = await this.tokenizer.readToken(iff.Header);
					const nextChunk = 2 * Math.round(chunkHeader.chunkSize / 2);
					const bytesRead = await this.readData(chunkHeader);
					await this.tokenizer.ignore(nextChunk - bytesRead);
				}
			} catch (err) {
				if (err instanceof strtok3.EndOfStreamError) debug(`End-of-stream`);
				else throw err;
			}
		}
		async readData(header) {
			var _a;
			switch (header.chunkID) {
				case "COMM":
					const common = await this.tokenizer.readToken(new AiffToken.Common(header, this.isCompressed));
					this.metadata.setFormat("bitsPerSample", common.sampleSize);
					this.metadata.setFormat("sampleRate", common.sampleRate);
					this.metadata.setFormat("numberOfChannels", common.numChannels);
					this.metadata.setFormat("numberOfSamples", common.numSampleFrames);
					this.metadata.setFormat("duration", common.numSampleFrames / common.sampleRate);
					this.metadata.setFormat("codec", (_a = common.compressionName) !== null && _a !== void 0 ? _a : compressionTypes[common.compressionType]);
					return header.chunkSize;
				case "ID3 ":
					const id3_data = await this.tokenizer.readToken(new Token.Uint8ArrayType(header.chunkSize));
					const rst = strtok3.fromBuffer(id3_data);
					await new ID3v2Parser_1.ID3v2Parser().parse(this.metadata, rst, this.options);
					return header.chunkSize;
				case "SSND":
					if (this.metadata.format.duration) this.metadata.setFormat("bitrate", 8 * header.chunkSize / this.metadata.format.duration);
					return 0;
				case "NAME":
				case "AUTH":
				case "(c) ":
				case "ANNO": return this.readTextChunk(header);
				default:
					debug(`Ignore chunk id=${header.chunkID}, size=${header.chunkSize}`);
					return 0;
			}
		}
		async readTextChunk(header) {
			(await this.tokenizer.readToken(new Token.StringType(header.chunkSize, "ascii"))).split("\0").map((v) => v.trim()).filter((v) => v && v.length > 0).forEach((v) => {
				this.metadata.addTag("AIFF", header.chunkID, v.trim());
			});
			return header.chunkSize;
		}
	};
	exports.AIFFParser = AIFFParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/asf/GUID.js
var require_GUID = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	/**
	* Ref:
	* - https://tools.ietf.org/html/draft-fleischman-asf-01, Appendix A: ASF GUIDs
	* - http://drang.s4.xrea.com/program/tips/id3tag/wmp/10_asf_guids.html
	* - http://drang.s4.xrea.com/program/tips/id3tag/wmp/index.html
	* - http://drang.s4.xrea.com/program/tips/id3tag/wmp/10_asf_guids.html
	*
	* ASF File Structure:
	* - https://msdn.microsoft.com/en-us/library/windows/desktop/ee663575(v=vs.85).aspx
	*
	* ASF GUIDs:
	* - http://drang.s4.xrea.com/program/tips/id3tag/wmp/10_asf_guids.html
	* - https://github.com/dji-sdk/FFmpeg/blob/master/libavformat/asf.c
	*/
	var GUID = class GUID {
		static fromBin(bin, offset = 0) {
			return new GUID(this.decode(bin, offset));
		}
		/**
		* Decode GUID in format like "B503BF5F-2EA9-CF11-8EE3-00C00C205365"
		* @param objectId Binary GUID
		* @param offset Read offset in bytes, default 0
		* @returns GUID as dashed hexadecimal representation
		*/
		static decode(objectId, offset = 0) {
			return (objectId.readUInt32LE(offset).toString(16) + "-" + objectId.readUInt16LE(offset + 4).toString(16) + "-" + objectId.readUInt16LE(offset + 6).toString(16) + "-" + objectId.readUInt16BE(offset + 8).toString(16) + "-" + objectId.slice(offset + 10, offset + 16).toString("hex")).toUpperCase();
		}
		/**
		* Decode stream type
		* @param mediaType Media type GUID
		* @returns Media type
		*/
		static decodeMediaType(mediaType) {
			switch (mediaType.str) {
				case GUID.AudioMedia.str: return "audio";
				case GUID.VideoMedia.str: return "video";
				case GUID.CommandMedia.str: return "command";
				case GUID.Degradable_JPEG_Media.str: return "degradable-jpeg";
				case GUID.FileTransferMedia.str: return "file-transfer";
				case GUID.BinaryMedia.str: return "binary";
			}
		}
		/**
		* Encode GUID
		* @param guid GUID like: "B503BF5F-2EA9-CF11-8EE3-00C00C205365"
		* @returns Encoded Binary GUID
		*/
		static encode(str) {
			const bin = Buffer.alloc(16);
			bin.writeUInt32LE(parseInt(str.slice(0, 8), 16), 0);
			bin.writeUInt16LE(parseInt(str.slice(9, 13), 16), 4);
			bin.writeUInt16LE(parseInt(str.slice(14, 18), 16), 6);
			Buffer.from(str.slice(19, 23), "hex").copy(bin, 8);
			Buffer.from(str.slice(24), "hex").copy(bin, 10);
			return bin;
		}
		constructor(str) {
			this.str = str;
		}
		equals(guid) {
			return this.str === guid.str;
		}
		toBin() {
			return GUID.encode(this.str);
		}
	};
	GUID.HeaderObject = new GUID("75B22630-668E-11CF-A6D9-00AA0062CE6C");
	GUID.DataObject = new GUID("75B22636-668E-11CF-A6D9-00AA0062CE6C");
	GUID.SimpleIndexObject = new GUID("33000890-E5B1-11CF-89F4-00A0C90349CB");
	GUID.IndexObject = new GUID("D6E229D3-35DA-11D1-9034-00A0C90349BE");
	GUID.MediaObjectIndexObject = new GUID("FEB103F8-12AD-4C64-840F-2A1D2F7AD48C");
	GUID.TimecodeIndexObject = new GUID("3CB73FD0-0C4A-4803-953D-EDF7B6228F0C");
	GUID.FilePropertiesObject = new GUID("8CABDCA1-A947-11CF-8EE4-00C00C205365");
	GUID.StreamPropertiesObject = new GUID("B7DC0791-A9B7-11CF-8EE6-00C00C205365");
	GUID.HeaderExtensionObject = new GUID("5FBF03B5-A92E-11CF-8EE3-00C00C205365");
	GUID.CodecListObject = new GUID("86D15240-311D-11D0-A3A4-00A0C90348F6");
	GUID.ScriptCommandObject = new GUID("1EFB1A30-0B62-11D0-A39B-00A0C90348F6");
	GUID.MarkerObject = new GUID("F487CD01-A951-11CF-8EE6-00C00C205365");
	GUID.BitrateMutualExclusionObject = new GUID("D6E229DC-35DA-11D1-9034-00A0C90349BE");
	GUID.ErrorCorrectionObject = new GUID("75B22635-668E-11CF-A6D9-00AA0062CE6C");
	GUID.ContentDescriptionObject = new GUID("75B22633-668E-11CF-A6D9-00AA0062CE6C");
	GUID.ExtendedContentDescriptionObject = new GUID("D2D0A440-E307-11D2-97F0-00A0C95EA850");
	GUID.ContentBrandingObject = new GUID("2211B3FA-BD23-11D2-B4B7-00A0C955FC6E");
	GUID.StreamBitratePropertiesObject = new GUID("7BF875CE-468D-11D1-8D82-006097C9A2B2");
	GUID.ContentEncryptionObject = new GUID("2211B3FB-BD23-11D2-B4B7-00A0C955FC6E");
	GUID.ExtendedContentEncryptionObject = new GUID("298AE614-2622-4C17-B935-DAE07EE9289C");
	GUID.DigitalSignatureObject = new GUID("2211B3FC-BD23-11D2-B4B7-00A0C955FC6E");
	GUID.PaddingObject = new GUID("1806D474-CADF-4509-A4BA-9AABCB96AAE8");
	GUID.ExtendedStreamPropertiesObject = new GUID("14E6A5CB-C672-4332-8399-A96952065B5A");
	GUID.AdvancedMutualExclusionObject = new GUID("A08649CF-4775-4670-8A16-6E35357566CD");
	GUID.GroupMutualExclusionObject = new GUID("D1465A40-5A79-4338-B71B-E36B8FD6C249");
	GUID.StreamPrioritizationObject = new GUID("D4FED15B-88D3-454F-81F0-ED5C45999E24");
	GUID.BandwidthSharingObject = new GUID("A69609E6-517B-11D2-B6AF-00C04FD908E9");
	GUID.LanguageListObject = new GUID("7C4346A9-EFE0-4BFC-B229-393EDE415C85");
	GUID.MetadataObject = new GUID("C5F8CBEA-5BAF-4877-8467-AA8C44FA4CCA");
	GUID.MetadataLibraryObject = new GUID("44231C94-9498-49D1-A141-1D134E457054");
	GUID.IndexParametersObject = new GUID("D6E229DF-35DA-11D1-9034-00A0C90349BE");
	GUID.MediaObjectIndexParametersObject = new GUID("6B203BAD-3F11-48E4-ACA8-D7613DE2CFA7");
	GUID.TimecodeIndexParametersObject = new GUID("F55E496D-9797-4B5D-8C8B-604DFE9BFB24");
	GUID.CompatibilityObject = new GUID("26F18B5D-4584-47EC-9F5F-0E651F0452C9");
	GUID.AdvancedContentEncryptionObject = new GUID("43058533-6981-49E6-9B74-AD12CB86D58C");
	GUID.AudioMedia = new GUID("F8699E40-5B4D-11CF-A8FD-00805F5C442B");
	GUID.VideoMedia = new GUID("BC19EFC0-5B4D-11CF-A8FD-00805F5C442B");
	GUID.CommandMedia = new GUID("59DACFC0-59E6-11D0-A3AC-00A0C90348F6");
	GUID.JFIF_Media = new GUID("B61BE100-5B4E-11CF-A8FD-00805F5C442B");
	GUID.Degradable_JPEG_Media = new GUID("35907DE0-E415-11CF-A917-00805F5C442B");
	GUID.FileTransferMedia = new GUID("91BD222C-F21C-497A-8B6D-5AA86BFC0185");
	GUID.BinaryMedia = new GUID("3AFB65E2-47EF-40F2-AC2C-70A90D71D343");
	GUID.ASF_Index_Placeholder_Object = new GUID("D9AADE20-7C17-4F9C-BC28-8555DD98E2A2");
	exports.default = GUID;
}));
//#endregion
//#region node_modules/music-metadata/lib/asf/AsfUtil.js
var require_AsfUtil = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AsfUtil = void 0;
	var Token = require_lib$2();
	var util = require_Util();
	var AsfUtil = class AsfUtil {
		static getParserForAttr(i) {
			return AsfUtil.attributeParsers[i];
		}
		static parseUnicodeAttr(uint8Array) {
			return util.stripNulls(util.decodeString(uint8Array, "utf16le"));
		}
		static parseByteArrayAttr(buf) {
			return Buffer.from(buf);
		}
		static parseBoolAttr(buf, offset = 0) {
			return AsfUtil.parseWordAttr(buf, offset) === 1;
		}
		static parseDWordAttr(buf, offset = 0) {
			return buf.readUInt32LE(offset);
		}
		static parseQWordAttr(buf, offset = 0) {
			return Token.UINT64_LE.get(buf, offset);
		}
		static parseWordAttr(buf, offset = 0) {
			return buf.readUInt16LE(offset);
		}
	};
	AsfUtil.attributeParsers = [
		AsfUtil.parseUnicodeAttr,
		AsfUtil.parseByteArrayAttr,
		AsfUtil.parseBoolAttr,
		AsfUtil.parseDWordAttr,
		AsfUtil.parseQWordAttr,
		AsfUtil.parseWordAttr,
		AsfUtil.parseByteArrayAttr
	];
	exports.AsfUtil = AsfUtil;
}));
//#endregion
//#region node_modules/music-metadata/lib/asf/AsfObject.js
var require_AsfObject = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.WmPictureToken = exports.MetadataLibraryObjectState = exports.MetadataObjectState = exports.ExtendedStreamPropertiesObjectState = exports.ExtendedContentDescriptionObjectState = exports.ContentDescriptionObjectState = exports.readCodecEntries = exports.HeaderExtensionObject = exports.StreamPropertiesObject = exports.FilePropertiesObject = exports.IgnoreObjectState = exports.State = exports.HeaderObjectToken = exports.TopLevelHeaderObjectToken = exports.DataType = void 0;
	var util = require_Util();
	var Token = require_lib$2();
	var GUID_1 = require_GUID();
	var AsfUtil_1 = require_AsfUtil();
	var ID3v2Token_1 = require_ID3v2Token();
	(function(DataType) {
		/**
		* Unicode string. The data consists of a sequence of Unicode characters.
		*/
		DataType[DataType["UnicodeString"] = 0] = "UnicodeString";
		/**
		* BYTE array. The type of data is implementation-specific.
		*/
		DataType[DataType["ByteArray"] = 1] = "ByteArray";
		/**
		* BOOL. The data is 2 bytes long and should be interpreted as a 16-bit unsigned integer. Only 0x0000 or 0x0001 are permitted values.
		*/
		DataType[DataType["Bool"] = 2] = "Bool";
		/**
		* DWORD. The data is 4 bytes long and should be interpreted as a 32-bit unsigned integer.
		*/
		DataType[DataType["DWord"] = 3] = "DWord";
		/**
		* QWORD. The data is 8 bytes long and should be interpreted as a 64-bit unsigned integer.
		*/
		DataType[DataType["QWord"] = 4] = "QWord";
		/**
		* WORD. The data is 2 bytes long and should be interpreted as a 16-bit unsigned integer.
		*/
		DataType[DataType["Word"] = 5] = "Word";
	})(exports.DataType || (exports.DataType = {}));
	/**
	* Token for: 3. ASF top-level Header Object
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3
	*/
	exports.TopLevelHeaderObjectToken = {
		len: 30,
		get: (buf, off) => {
			return {
				objectId: GUID_1.default.fromBin(new Token.BufferType(16).get(buf, off)),
				objectSize: Number(Token.UINT64_LE.get(buf, off + 16)),
				numberOfHeaderObjects: Token.UINT32_LE.get(buf, off + 24)
			};
		}
	};
	/**
	* Token for: 3.1 Header Object (mandatory, one only)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_1
	*/
	exports.HeaderObjectToken = {
		len: 24,
		get: (buf, off) => {
			return {
				objectId: GUID_1.default.fromBin(new Token.BufferType(16).get(buf, off)),
				objectSize: Number(Token.UINT64_LE.get(buf, off + 16))
			};
		}
	};
	var State = class {
		constructor(header) {
			this.len = Number(header.objectSize) - exports.HeaderObjectToken.len;
		}
		postProcessTag(tags, name, valueType, data) {
			if (name === "WM/Picture") tags.push({
				id: name,
				value: WmPictureToken.fromBuffer(data)
			});
			else {
				const parseAttr = AsfUtil_1.AsfUtil.getParserForAttr(valueType);
				if (!parseAttr) throw new Error("unexpected value headerType: " + valueType);
				tags.push({
					id: name,
					value: parseAttr(data)
				});
			}
		}
	};
	exports.State = State;
	var IgnoreObjectState = class extends State {
		constructor(header) {
			super(header);
		}
		get(buf, off) {
			return null;
		}
	};
	exports.IgnoreObjectState = IgnoreObjectState;
	/**
	* Token for: 3.2: File Properties Object (mandatory, one only)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_2
	*/
	var FilePropertiesObject = class extends State {
		constructor(header) {
			super(header);
		}
		get(buf, off) {
			return {
				fileId: GUID_1.default.fromBin(buf, off),
				fileSize: Token.UINT64_LE.get(buf, off + 16),
				creationDate: Token.UINT64_LE.get(buf, off + 24),
				dataPacketsCount: Token.UINT64_LE.get(buf, off + 32),
				playDuration: Token.UINT64_LE.get(buf, off + 40),
				sendDuration: Token.UINT64_LE.get(buf, off + 48),
				preroll: Token.UINT64_LE.get(buf, off + 56),
				flags: {
					broadcast: util.getBit(buf, off + 64, 24),
					seekable: util.getBit(buf, off + 64, 25)
				},
				minimumDataPacketSize: Token.UINT32_LE.get(buf, off + 68),
				maximumDataPacketSize: Token.UINT32_LE.get(buf, off + 72),
				maximumBitrate: Token.UINT32_LE.get(buf, off + 76)
			};
		}
	};
	FilePropertiesObject.guid = GUID_1.default.FilePropertiesObject;
	exports.FilePropertiesObject = FilePropertiesObject;
	/**
	* Token for: 3.3 Stream Properties Object (mandatory, one per stream)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_3
	*/
	var StreamPropertiesObject = class extends State {
		constructor(header) {
			super(header);
		}
		get(buf, off) {
			return {
				streamType: GUID_1.default.decodeMediaType(GUID_1.default.fromBin(buf, off)),
				errorCorrectionType: GUID_1.default.fromBin(buf, off + 8)
			};
		}
	};
	StreamPropertiesObject.guid = GUID_1.default.StreamPropertiesObject;
	exports.StreamPropertiesObject = StreamPropertiesObject;
	/**
	* 3.4: Header Extension Object (mandatory, one only)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_4
	*/
	var HeaderExtensionObject = class {
		constructor() {
			this.len = 22;
		}
		get(buf, off) {
			return {
				reserved1: GUID_1.default.fromBin(buf, off),
				reserved2: buf.readUInt16LE(off + 16),
				extensionDataSize: buf.readUInt32LE(off + 18)
			};
		}
	};
	HeaderExtensionObject.guid = GUID_1.default.HeaderExtensionObject;
	exports.HeaderExtensionObject = HeaderExtensionObject;
	/**
	* 3.5: The Codec List Object provides user-friendly information about the codecs and formats used to encode the content found in the ASF file.
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_5
	*/
	var CodecListObjectHeader = {
		len: 20,
		get: (buf, off) => {
			return { entryCount: buf.readUInt16LE(off + 16) };
		}
	};
	async function readString(tokenizer) {
		const length = await tokenizer.readNumber(Token.UINT16_LE);
		return (await tokenizer.readToken(new Token.StringType(length * 2, "utf16le"))).replace("\0", "");
	}
	/**
	* 3.5: Read the Codec-List-Object, which provides user-friendly information about the codecs and formats used to encode the content found in the ASF file.
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_5
	*/
	async function readCodecEntries(tokenizer) {
		const codecHeader = await tokenizer.readToken(CodecListObjectHeader);
		const entries = [];
		for (let i = 0; i < codecHeader.entryCount; ++i) entries.push(await readCodecEntry(tokenizer));
		return entries;
	}
	exports.readCodecEntries = readCodecEntries;
	async function readInformation(tokenizer) {
		const length = await tokenizer.readNumber(Token.UINT16_LE);
		const buf = Buffer.alloc(length);
		await tokenizer.readBuffer(buf);
		return buf;
	}
	/**
	* Read Codec-Entries
	* @param tokenizer
	*/
	async function readCodecEntry(tokenizer) {
		const type = await tokenizer.readNumber(Token.UINT16_LE);
		return {
			type: {
				videoCodec: (type & 1) === 1,
				audioCodec: (type & 2) === 2
			},
			codecName: await readString(tokenizer),
			description: await readString(tokenizer),
			information: await readInformation(tokenizer)
		};
	}
	/**
	* 3.10 Content Description Object (optional, one only)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_10
	*/
	var ContentDescriptionObjectState = class ContentDescriptionObjectState extends State {
		constructor(header) {
			super(header);
		}
		get(buf, off) {
			const tags = [];
			let pos = off + 10;
			for (let i = 0; i < ContentDescriptionObjectState.contentDescTags.length; ++i) {
				const length = buf.readUInt16LE(off + i * 2);
				if (length > 0) {
					const tagName = ContentDescriptionObjectState.contentDescTags[i];
					const end = pos + length;
					tags.push({
						id: tagName,
						value: AsfUtil_1.AsfUtil.parseUnicodeAttr(buf.slice(pos, end))
					});
					pos = end;
				}
			}
			return tags;
		}
	};
	ContentDescriptionObjectState.guid = GUID_1.default.ContentDescriptionObject;
	ContentDescriptionObjectState.contentDescTags = [
		"Title",
		"Author",
		"Copyright",
		"Description",
		"Rating"
	];
	exports.ContentDescriptionObjectState = ContentDescriptionObjectState;
	/**
	* 3.11 Extended Content Description Object (optional, one only)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/03_asf_top_level_header_object.html#3_11
	*/
	var ExtendedContentDescriptionObjectState = class extends State {
		constructor(header) {
			super(header);
		}
		get(buf, off) {
			const tags = [];
			const attrCount = buf.readUInt16LE(off);
			let pos = off + 2;
			for (let i = 0; i < attrCount; i += 1) {
				const nameLen = buf.readUInt16LE(pos);
				pos += 2;
				const name = AsfUtil_1.AsfUtil.parseUnicodeAttr(buf.slice(pos, pos + nameLen));
				pos += nameLen;
				const valueType = buf.readUInt16LE(pos);
				pos += 2;
				const valueLen = buf.readUInt16LE(pos);
				pos += 2;
				const value = buf.slice(pos, pos + valueLen);
				pos += valueLen;
				this.postProcessTag(tags, name, valueType, value);
			}
			return tags;
		}
	};
	ExtendedContentDescriptionObjectState.guid = GUID_1.default.ExtendedContentDescriptionObject;
	exports.ExtendedContentDescriptionObjectState = ExtendedContentDescriptionObjectState;
	/**
	* 4.1 Extended Stream Properties Object (optional, 1 per media stream)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/04_objects_in_the_asf_header_extension_object.html#4_1
	*/
	var ExtendedStreamPropertiesObjectState = class extends State {
		constructor(header) {
			super(header);
		}
		get(buf, off) {
			return {
				startTime: Token.UINT64_LE.get(buf, off),
				endTime: Token.UINT64_LE.get(buf, off + 8),
				dataBitrate: buf.readInt32LE(off + 12),
				bufferSize: buf.readInt32LE(off + 16),
				initialBufferFullness: buf.readInt32LE(off + 20),
				alternateDataBitrate: buf.readInt32LE(off + 24),
				alternateBufferSize: buf.readInt32LE(off + 28),
				alternateInitialBufferFullness: buf.readInt32LE(off + 32),
				maximumObjectSize: buf.readInt32LE(off + 36),
				flags: {
					reliableFlag: util.getBit(buf, off + 40, 0),
					seekableFlag: util.getBit(buf, off + 40, 1),
					resendLiveCleanpointsFlag: util.getBit(buf, off + 40, 2)
				},
				streamNumber: buf.readInt16LE(off + 42),
				streamLanguageId: buf.readInt16LE(off + 44),
				averageTimePerFrame: buf.readInt32LE(off + 52),
				streamNameCount: buf.readInt32LE(off + 54),
				payloadExtensionSystems: buf.readInt32LE(off + 56),
				streamNames: [],
				streamPropertiesObject: null
			};
		}
	};
	ExtendedStreamPropertiesObjectState.guid = GUID_1.default.ExtendedStreamPropertiesObject;
	exports.ExtendedStreamPropertiesObjectState = ExtendedStreamPropertiesObjectState;
	/**
	* 4.7  Metadata Object (optional, 0 or 1)
	* Ref: http://drang.s4.xrea.com/program/tips/id3tag/wmp/04_objects_in_the_asf_header_extension_object.html#4_7
	*/
	var MetadataObjectState = class extends State {
		constructor(header) {
			super(header);
		}
		get(uint8Array, off) {
			const tags = [];
			const buf = Buffer.from(uint8Array);
			const descriptionRecordsCount = buf.readUInt16LE(off);
			let pos = off + 2;
			for (let i = 0; i < descriptionRecordsCount; i += 1) {
				pos += 4;
				const nameLen = buf.readUInt16LE(pos);
				pos += 2;
				const dataType = buf.readUInt16LE(pos);
				pos += 2;
				const dataLen = buf.readUInt32LE(pos);
				pos += 4;
				const name = AsfUtil_1.AsfUtil.parseUnicodeAttr(buf.slice(pos, pos + nameLen));
				pos += nameLen;
				const data = buf.slice(pos, pos + dataLen);
				pos += dataLen;
				this.postProcessTag(tags, name, dataType, data);
			}
			return tags;
		}
	};
	MetadataObjectState.guid = GUID_1.default.MetadataObject;
	exports.MetadataObjectState = MetadataObjectState;
	var MetadataLibraryObjectState = class extends MetadataObjectState {
		constructor(header) {
			super(header);
		}
	};
	MetadataLibraryObjectState.guid = GUID_1.default.MetadataLibraryObject;
	exports.MetadataLibraryObjectState = MetadataLibraryObjectState;
	/**
	* Ref: https://msdn.microsoft.com/en-us/library/windows/desktop/dd757977(v=vs.85).aspx
	*/
	var WmPictureToken = class WmPictureToken {
		static fromBase64(base64str) {
			return this.fromBuffer(Buffer.from(base64str, "base64"));
		}
		static fromBuffer(buffer) {
			return new WmPictureToken(buffer.length).get(buffer, 0);
		}
		constructor(len) {
			this.len = len;
		}
		get(buffer, offset) {
			const typeId = buffer.readUInt8(offset++);
			const size = buffer.readInt32LE(offset);
			let index = 5;
			while (buffer.readUInt16BE(index) !== 0) index += 2;
			const format = buffer.slice(5, index).toString("utf16le");
			while (buffer.readUInt16BE(index) !== 0) index += 2;
			const description = buffer.slice(5, index).toString("utf16le");
			return {
				type: ID3v2Token_1.AttachedPictureType[typeId],
				format,
				description,
				size,
				data: buffer.slice(index + 4)
			};
		}
	};
	exports.WmPictureToken = WmPictureToken;
}));
//#endregion
//#region node_modules/music-metadata/lib/asf/AsfParser.js
var require_AsfParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AsfParser = void 0;
	var debug_1 = require_browser$3();
	var type_1 = require_type();
	var GUID_1 = require_GUID();
	var AsfObject = require_AsfObject();
	var BasicParser_1 = require_BasicParser();
	var debug = (0, debug_1.default)("music-metadata:parser:ASF");
	var headerType = "asf";
	/**
	* Windows Media Metadata Usage Guidelines
	* - Ref: https://msdn.microsoft.com/en-us/library/ms867702.aspx
	*
	* Ref:
	* - https://tools.ietf.org/html/draft-fleischman-asf-01
	* - https://hwiegman.home.xs4all.nl/fileformats/asf/ASF_Specification.pdf
	* - http://drang.s4.xrea.com/program/tips/id3tag/wmp/index.html
	* - https://msdn.microsoft.com/en-us/library/windows/desktop/ee663575(v=vs.85).aspx
	*/
	var AsfParser = class extends BasicParser_1.BasicParser {
		async parse() {
			const header = await this.tokenizer.readToken(AsfObject.TopLevelHeaderObjectToken);
			if (!header.objectId.equals(GUID_1.default.HeaderObject)) throw new Error("expected asf header; but was not found; got: " + header.objectId.str);
			try {
				await this.parseObjectHeader(header.numberOfHeaderObjects);
			} catch (err) {
				debug("Error while parsing ASF: %s", err);
			}
		}
		async parseObjectHeader(numberOfObjectHeaders) {
			let tags;
			do {
				const header = await this.tokenizer.readToken(AsfObject.HeaderObjectToken);
				debug("header GUID=%s", header.objectId.str);
				switch (header.objectId.str) {
					case AsfObject.FilePropertiesObject.guid.str:
						const fpo = await this.tokenizer.readToken(new AsfObject.FilePropertiesObject(header));
						this.metadata.setFormat("duration", Number(fpo.playDuration / BigInt(1e3)) / 1e4 - Number(fpo.preroll) / 1e3);
						this.metadata.setFormat("bitrate", fpo.maximumBitrate);
						break;
					case AsfObject.StreamPropertiesObject.guid.str:
						const spo = await this.tokenizer.readToken(new AsfObject.StreamPropertiesObject(header));
						this.metadata.setFormat("container", "ASF/" + spo.streamType);
						break;
					case AsfObject.HeaderExtensionObject.guid.str:
						const extHeader = await this.tokenizer.readToken(new AsfObject.HeaderExtensionObject());
						await this.parseExtensionObject(extHeader.extensionDataSize);
						break;
					case AsfObject.ContentDescriptionObjectState.guid.str:
						tags = await this.tokenizer.readToken(new AsfObject.ContentDescriptionObjectState(header));
						this.addTags(tags);
						break;
					case AsfObject.ExtendedContentDescriptionObjectState.guid.str:
						tags = await this.tokenizer.readToken(new AsfObject.ExtendedContentDescriptionObjectState(header));
						this.addTags(tags);
						break;
					case GUID_1.default.CodecListObject.str:
						const codecs = await AsfObject.readCodecEntries(this.tokenizer);
						codecs.forEach((codec) => {
							this.metadata.addStreamInfo({
								type: codec.type.videoCodec ? type_1.TrackType.video : type_1.TrackType.audio,
								codecName: codec.codecName
							});
						});
						const audioCodecs = codecs.filter((codec) => codec.type.audioCodec).map((codec) => codec.codecName).join("/");
						this.metadata.setFormat("codec", audioCodecs);
						break;
					case GUID_1.default.StreamBitratePropertiesObject.str:
						await this.tokenizer.ignore(header.objectSize - AsfObject.HeaderObjectToken.len);
						break;
					case GUID_1.default.PaddingObject.str:
						debug("Padding: %s bytes", header.objectSize - AsfObject.HeaderObjectToken.len);
						await this.tokenizer.ignore(header.objectSize - AsfObject.HeaderObjectToken.len);
						break;
					default:
						this.metadata.addWarning("Ignore ASF-Object-GUID: " + header.objectId.str);
						debug("Ignore ASF-Object-GUID: %s", header.objectId.str);
						await this.tokenizer.readToken(new AsfObject.IgnoreObjectState(header));
				}
			} while (--numberOfObjectHeaders);
		}
		addTags(tags) {
			tags.forEach((tag) => {
				this.metadata.addTag(headerType, tag.id, tag.value);
			});
		}
		async parseExtensionObject(extensionSize) {
			do {
				const header = await this.tokenizer.readToken(AsfObject.HeaderObjectToken);
				const remaining = header.objectSize - AsfObject.HeaderObjectToken.len;
				switch (header.objectId.str) {
					case AsfObject.ExtendedStreamPropertiesObjectState.guid.str:
						await this.tokenizer.readToken(new AsfObject.ExtendedStreamPropertiesObjectState(header));
						break;
					case AsfObject.MetadataObjectState.guid.str:
						const moTags = await this.tokenizer.readToken(new AsfObject.MetadataObjectState(header));
						this.addTags(moTags);
						break;
					case AsfObject.MetadataLibraryObjectState.guid.str:
						const mlTags = await this.tokenizer.readToken(new AsfObject.MetadataLibraryObjectState(header));
						this.addTags(mlTags);
						break;
					case GUID_1.default.PaddingObject.str:
						await this.tokenizer.ignore(remaining);
						break;
					case GUID_1.default.CompatibilityObject.str:
						this.tokenizer.ignore(remaining);
						break;
					case GUID_1.default.ASF_Index_Placeholder_Object.str:
						await this.tokenizer.ignore(remaining);
						break;
					default:
						this.metadata.addWarning("Ignore ASF-Object-GUID: " + header.objectId.str);
						await this.tokenizer.readToken(new AsfObject.IgnoreObjectState(header));
						break;
				}
				extensionSize -= header.objectSize;
			} while (extensionSize > 0);
		}
	};
	exports.AsfParser = AsfParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/vorbis/Vorbis.js
var require_Vorbis = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.IdentificationHeader = exports.CommonHeader = exports.VorbisPictureToken = void 0;
	var Token = require_lib$2();
	var ID3v2Token_1 = require_ID3v2Token();
	exports.VorbisPictureToken = class VorbisPictureToken {
		static fromBase64(base64str) {
			return this.fromBuffer(Buffer.from(base64str, "base64"));
		}
		static fromBuffer(buffer) {
			return new VorbisPictureToken(buffer.length).get(buffer, 0);
		}
		constructor(len) {
			this.len = len;
		}
		get(buffer, offset) {
			const type = ID3v2Token_1.AttachedPictureType[Token.UINT32_BE.get(buffer, offset)];
			const mimeLen = Token.UINT32_BE.get(buffer, offset += 4);
			const format = buffer.toString("utf-8", offset += 4, offset + mimeLen);
			const descLen = Token.UINT32_BE.get(buffer, offset += mimeLen);
			const description = buffer.toString("utf-8", offset += 4, offset + descLen);
			const width = Token.UINT32_BE.get(buffer, offset += descLen);
			const height = Token.UINT32_BE.get(buffer, offset += 4);
			const colour_depth = Token.UINT32_BE.get(buffer, offset += 4);
			const indexed_color = Token.UINT32_BE.get(buffer, offset += 4);
			const picDataLen = Token.UINT32_BE.get(buffer, offset += 4);
			return {
				type,
				format,
				description,
				width,
				height,
				colour_depth,
				indexed_color,
				data: Buffer.from(buffer.slice(offset += 4, offset + picDataLen))
			};
		}
	};
	/**
	* Comment header decoder
	* Ref: https://xiph.org/vorbis/doc/Vorbis_I_spec.html#x1-620004.2.1
	*/
	exports.CommonHeader = {
		len: 7,
		get: (buf, off) => {
			return {
				packetType: buf.readUInt8(off),
				vorbis: new Token.StringType(6, "ascii").get(buf, off + 1)
			};
		}
	};
	/**
	* Identification header decoder
	* Ref: https://xiph.org/vorbis/doc/Vorbis_I_spec.html#x1-630004.2.2
	*/
	exports.IdentificationHeader = {
		len: 23,
		get: (uint8Array, off) => {
			const dataView = new DataView(uint8Array.buffer, uint8Array.byteOffset);
			return {
				version: dataView.getUint32(off + 0, true),
				channelMode: dataView.getUint8(off + 4),
				sampleRate: dataView.getUint32(off + 5, true),
				bitrateMax: dataView.getUint32(off + 9, true),
				bitrateNominal: dataView.getUint32(off + 13, true),
				bitrateMin: dataView.getUint32(off + 17, true)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/id3v2/AbstractID3Parser.js
var require_AbstractID3Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.AbstractID3Parser = void 0;
	var core_1 = require_core$2();
	var debug_1 = require_browser$3();
	var ID3v2Token_1 = require_ID3v2Token();
	var ID3v2Parser_1 = require_ID3v2Parser();
	var ID3v1Parser_1 = require_ID3v1Parser();
	var BasicParser_1 = require_BasicParser();
	var debug = (0, debug_1.default)("music-metadata:parser:ID3");
	/**
	* Abstract parser which tries take ID3v2 and ID3v1 headers.
	*/
	var AbstractID3Parser = class extends BasicParser_1.BasicParser {
		constructor() {
			super(...arguments);
			this.id3parser = new ID3v2Parser_1.ID3v2Parser();
		}
		static async startsWithID3v2Header(tokenizer) {
			return (await tokenizer.peekToken(ID3v2Token_1.ID3v2Header)).fileIdentifier === "ID3";
		}
		async parse() {
			try {
				await this.parseID3v2();
			} catch (err) {
				if (err instanceof core_1.EndOfStreamError) debug(`End-of-stream`);
				else throw err;
			}
		}
		finalize() {}
		async parseID3v2() {
			await this.tryReadId3v2Headers();
			debug("End of ID3v2 header, go to MPEG-parser: pos=%s", this.tokenizer.position);
			await this.postId3v2Parse();
			if (this.options.skipPostHeaders && this.metadata.hasAny()) this.finalize();
			else {
				await new ID3v1Parser_1.ID3v1Parser().init(this.metadata, this.tokenizer, this.options).parse();
				this.finalize();
			}
		}
		async tryReadId3v2Headers() {
			if ((await this.tokenizer.peekToken(ID3v2Token_1.ID3v2Header)).fileIdentifier === "ID3") {
				debug("Found ID3v2 header, pos=%s", this.tokenizer.position);
				await this.id3parser.parse(this.metadata, this.tokenizer, this.options);
				return this.tryReadId3v2Headers();
			}
		}
	};
	exports.AbstractID3Parser = AbstractID3Parser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/vorbis/VorbisDecoder.js
var require_VorbisDecoder = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.VorbisDecoder = void 0;
	var Token = require_lib$2();
	var VorbisDecoder = class {
		constructor(data, offset) {
			this.data = data;
			this.offset = offset;
		}
		readInt32() {
			const value = Token.UINT32_LE.get(this.data, this.offset);
			this.offset += 4;
			return value;
		}
		readStringUtf8() {
			const len = this.readInt32();
			const value = Buffer.from(this.data).toString("utf-8", this.offset, this.offset + len);
			this.offset += len;
			return value;
		}
		parseUserComment() {
			const offset0 = this.offset;
			const v = this.readStringUtf8();
			const idx = v.indexOf("=");
			return {
				key: v.slice(0, idx).toUpperCase(),
				value: v.slice(idx + 1),
				len: this.offset - offset0
			};
		}
	};
	exports.VorbisDecoder = VorbisDecoder;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/vorbis/VorbisParser.js
var require_VorbisParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.VorbisParser = void 0;
	var Token = require_lib$2();
	var debug_1 = require_browser$3();
	var VorbisDecoder_1 = require_VorbisDecoder();
	var Vorbis_1 = require_Vorbis();
	var debug = (0, debug_1.default)("music-metadata:parser:ogg:vorbis1");
	/**
	* Vorbis 1 Parser.
	* Used by OggParser
	*/
	var VorbisParser = class {
		constructor(metadata, options) {
			this.metadata = metadata;
			this.options = options;
			this.pageSegments = [];
		}
		/**
		* Vorbis 1 parser
		* @param header Ogg Page Header
		* @param pageData Page data
		*/
		parsePage(header, pageData) {
			if (header.headerType.firstPage) this.parseFirstPage(header, pageData);
			else {
				if (header.headerType.continued) {
					if (this.pageSegments.length === 0) throw new Error("Cannot continue on previous page");
					this.pageSegments.push(pageData);
				}
				if (header.headerType.lastPage || !header.headerType.continued) {
					if (this.pageSegments.length > 0) {
						const fullPage = Buffer.concat(this.pageSegments);
						this.parseFullPage(fullPage);
					}
					this.pageSegments = header.headerType.lastPage ? [] : [pageData];
				}
			}
			if (header.headerType.lastPage) this.calculateDuration(header);
		}
		flush() {
			this.parseFullPage(Buffer.concat(this.pageSegments));
		}
		parseUserComment(pageData, offset) {
			const tag = new VorbisDecoder_1.VorbisDecoder(pageData, offset).parseUserComment();
			this.addTag(tag.key, tag.value);
			return tag.len;
		}
		addTag(id, value) {
			if (id === "METADATA_BLOCK_PICTURE" && typeof value === "string") {
				if (this.options.skipCovers) {
					debug(`Ignore picture`);
					return;
				}
				value = Vorbis_1.VorbisPictureToken.fromBase64(value);
				debug(`Push picture: id=${id}, format=${value.format}`);
			} else debug(`Push tag: id=${id}, value=${value}`);
			this.metadata.addTag("vorbis", id, value);
		}
		calculateDuration(header) {
			if (this.metadata.format.sampleRate && header.absoluteGranulePosition >= 0) {
				this.metadata.setFormat("numberOfSamples", header.absoluteGranulePosition);
				this.metadata.setFormat("duration", this.metadata.format.numberOfSamples / this.metadata.format.sampleRate);
			}
		}
		/**
		* Parse first Ogg/Vorbis page
		* @param {IPageHeader} header
		* @param {Buffer} pageData
		*/
		parseFirstPage(header, pageData) {
			this.metadata.setFormat("codec", "Vorbis I");
			debug("Parse first page");
			const commonHeader = Vorbis_1.CommonHeader.get(pageData, 0);
			if (commonHeader.vorbis !== "vorbis") throw new Error("Metadata does not look like Vorbis");
			if (commonHeader.packetType === 1) {
				const idHeader = Vorbis_1.IdentificationHeader.get(pageData, Vorbis_1.CommonHeader.len);
				this.metadata.setFormat("sampleRate", idHeader.sampleRate);
				this.metadata.setFormat("bitrate", idHeader.bitrateNominal);
				this.metadata.setFormat("numberOfChannels", idHeader.channelMode);
				debug("sample-rate=%s[hz], bitrate=%s[b/s], channel-mode=%s", idHeader.sampleRate, idHeader.bitrateNominal, idHeader.channelMode);
			} else throw new Error("First Ogg page should be type 1: the identification header");
		}
		parseFullPage(pageData) {
			const commonHeader = Vorbis_1.CommonHeader.get(pageData, 0);
			debug("Parse full page: type=%s, byteLength=%s", commonHeader.packetType, pageData.byteLength);
			switch (commonHeader.packetType) {
				case 3: return this.parseUserCommentList(pageData, Vorbis_1.CommonHeader.len);
				case 1:
				case 5: break;
			}
		}
		/**
		* Ref: https://xiph.org/vorbis/doc/Vorbis_I_spec.html#x1-840005.2
		*/
		parseUserCommentList(pageData, offset) {
			const strLen = Token.UINT32_LE.get(pageData, offset);
			offset += 4;
			offset += strLen;
			let userCommentListLength = Token.UINT32_LE.get(pageData, offset);
			offset += 4;
			while (userCommentListLength-- > 0) offset += this.parseUserComment(pageData, offset);
		}
	};
	exports.VorbisParser = VorbisParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/flac/FlacParser.js
var require_FlacParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.FlacParser = void 0;
	var token_types_1 = require_lib$2();
	var debug_1 = require_browser$3();
	var util = require_Util();
	var Vorbis_1 = require_Vorbis();
	var AbstractID3Parser_1 = require_AbstractID3Parser();
	var FourCC_1 = require_FourCC();
	var VorbisParser_1 = require_VorbisParser();
	var VorbisDecoder_1 = require_VorbisDecoder();
	var debug = (0, debug_1.default)("music-metadata:parser:FLAC");
	/**
	* FLAC supports up to 128 kinds of metadata blocks; currently the following are defined:
	* ref: https://xiph.org/flac/format.html#metadata_block
	*/
	var BlockType;
	(function(BlockType) {
		BlockType[BlockType["STREAMINFO"] = 0] = "STREAMINFO";
		BlockType[BlockType["PADDING"] = 1] = "PADDING";
		BlockType[BlockType["APPLICATION"] = 2] = "APPLICATION";
		BlockType[BlockType["SEEKTABLE"] = 3] = "SEEKTABLE";
		BlockType[BlockType["VORBIS_COMMENT"] = 4] = "VORBIS_COMMENT";
		BlockType[BlockType["CUESHEET"] = 5] = "CUESHEET";
		BlockType[BlockType["PICTURE"] = 6] = "PICTURE";
	})(BlockType || (BlockType = {}));
	var FlacParser = class extends AbstractID3Parser_1.AbstractID3Parser {
		constructor() {
			super(...arguments);
			this.padding = 0;
		}
		/**
		* Initialize parser with output (metadata), input (tokenizer) & parsing options (options).
		* @param {INativeMetadataCollector} metadata Output
		* @param {ITokenizer} tokenizer Input
		* @param {IOptions} options Parsing options
		*/
		init(metadata, tokenizer, options) {
			super.init(metadata, tokenizer, options);
			this.vorbisParser = new VorbisParser_1.VorbisParser(metadata, options);
			return this;
		}
		async postId3v2Parse() {
			if ((await this.tokenizer.readToken(FourCC_1.FourCcToken)).toString() !== "fLaC") throw new Error("Invalid FLAC preamble");
			let blockHeader;
			do {
				blockHeader = await this.tokenizer.readToken(Metadata.BlockHeader);
				await this.parseDataBlock(blockHeader);
			} while (!blockHeader.lastBlock);
			if (this.tokenizer.fileInfo.size && this.metadata.format.duration) {
				const dataSize = this.tokenizer.fileInfo.size - this.tokenizer.position;
				this.metadata.setFormat("bitrate", 8 * dataSize / this.metadata.format.duration);
			}
		}
		parseDataBlock(blockHeader) {
			debug(`blockHeader type=${blockHeader.type}, length=${blockHeader.length}`);
			switch (blockHeader.type) {
				case BlockType.STREAMINFO: return this.parseBlockStreamInfo(blockHeader.length);
				case BlockType.PADDING:
					this.padding += blockHeader.length;
					break;
				case BlockType.APPLICATION: break;
				case BlockType.SEEKTABLE: break;
				case BlockType.VORBIS_COMMENT: return this.parseComment(blockHeader.length);
				case BlockType.CUESHEET: break;
				case BlockType.PICTURE: return this.parsePicture(blockHeader.length).then();
				default: this.metadata.addWarning("Unknown block type: " + blockHeader.type);
			}
			return this.tokenizer.ignore(blockHeader.length).then();
		}
		/**
		* Parse STREAMINFO
		*/
		async parseBlockStreamInfo(dataLen) {
			if (dataLen !== Metadata.BlockStreamInfo.len) throw new Error("Unexpected block-stream-info length");
			const streamInfo = await this.tokenizer.readToken(Metadata.BlockStreamInfo);
			this.metadata.setFormat("container", "FLAC");
			this.metadata.setFormat("codec", "FLAC");
			this.metadata.setFormat("lossless", true);
			this.metadata.setFormat("numberOfChannels", streamInfo.channels);
			this.metadata.setFormat("bitsPerSample", streamInfo.bitsPerSample);
			this.metadata.setFormat("sampleRate", streamInfo.sampleRate);
			if (streamInfo.totalSamples > 0) this.metadata.setFormat("duration", streamInfo.totalSamples / streamInfo.sampleRate);
		}
		/**
		* Parse VORBIS_COMMENT
		* Ref: https://www.xiph.org/vorbis/doc/Vorbis_I_spec.html#x1-640004.2.3
		*/
		async parseComment(dataLen) {
			const data = await this.tokenizer.readToken(new token_types_1.Uint8ArrayType(dataLen));
			const decoder = new VorbisDecoder_1.VorbisDecoder(data, 0);
			decoder.readStringUtf8();
			const commentListLength = decoder.readInt32();
			for (let i = 0; i < commentListLength; i++) {
				const tag = decoder.parseUserComment();
				this.vorbisParser.addTag(tag.key, tag.value);
			}
		}
		async parsePicture(dataLen) {
			if (this.options.skipCovers) return this.tokenizer.ignore(dataLen);
			else {
				const picture = await this.tokenizer.readToken(new Vorbis_1.VorbisPictureToken(dataLen));
				this.vorbisParser.addTag("METADATA_BLOCK_PICTURE", picture);
			}
		}
	};
	exports.FlacParser = FlacParser;
	var Metadata = class {};
	Metadata.BlockHeader = {
		len: 4,
		get: (buf, off) => {
			return {
				lastBlock: util.getBit(buf, off, 7),
				type: util.getBitAllignedNumber(buf, off, 1, 7),
				length: token_types_1.UINT24_BE.get(buf, off + 1)
			};
		}
	};
	/**
	* METADATA_BLOCK_DATA
	* Ref: https://xiph.org/flac/format.html#metadata_block_streaminfo
	*/
	Metadata.BlockStreamInfo = {
		len: 34,
		get: (buf, off) => {
			return {
				minimumBlockSize: token_types_1.UINT16_BE.get(buf, off),
				maximumBlockSize: token_types_1.UINT16_BE.get(buf, off + 2) / 1e3,
				minimumFrameSize: token_types_1.UINT24_BE.get(buf, off + 4),
				maximumFrameSize: token_types_1.UINT24_BE.get(buf, off + 7),
				sampleRate: token_types_1.UINT24_BE.get(buf, off + 10) >> 4,
				channels: util.getBitAllignedNumber(buf, off + 12, 4, 3) + 1,
				bitsPerSample: util.getBitAllignedNumber(buf, off + 12, 7, 5) + 1,
				totalSamples: util.getBitAllignedNumber(buf, off + 13, 4, 36),
				fileMD5: new token_types_1.Uint8ArrayType(16).get(buf, off + 18)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/mp4/AtomToken.js
var require_AtomToken = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ChapterText = exports.StcoAtom = exports.StszAtom = exports.StscAtom = exports.SampleToChunkToken = exports.SttsAtom = exports.TimeToSampleToken = exports.SoundSampleDescriptionV0 = exports.SoundSampleDescriptionVersion = exports.StsdAtom = exports.TrackHeaderAtom = exports.NameAtom = exports.DataAtom = exports.MvhdAtom = exports.MdhdAtom = exports.FixedLengthAtom = exports.mhdr = exports.tkhd = exports.ftyp = exports.ExtendedSize = exports.Header = void 0;
	var Token = require_lib$2();
	var debug_1 = require_browser$3();
	var FourCC_1 = require_FourCC();
	var debug = (0, debug_1.default)("music-metadata:parser:MP4:atom");
	exports.Header = {
		len: 8,
		get: (buf, off) => {
			const length = Token.UINT32_BE.get(buf, off);
			if (length < 0) throw new Error("Invalid atom header length");
			return {
				length: BigInt(length),
				name: new Token.StringType(4, "binary").get(buf, off + 4)
			};
		},
		put: (buf, off, hdr) => {
			Token.UINT32_BE.put(buf, off, Number(hdr.length));
			return FourCC_1.FourCcToken.put(buf, off + 4, hdr.name);
		}
	};
	/**
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap1/qtff1.html#//apple_ref/doc/uid/TP40000939-CH203-38190
	*/
	exports.ExtendedSize = Token.UINT64_BE;
	exports.ftyp = {
		len: 4,
		get: (buf, off) => {
			return { type: new Token.StringType(4, "ascii").get(buf, off) };
		}
	};
	exports.tkhd = {
		len: 4,
		get: (buf, off) => {
			return { type: new Token.StringType(4, "ascii").get(buf, off) };
		}
	};
	/**
	* Token: Movie Header Atom
	*/
	exports.mhdr = {
		len: 8,
		get: (buf, off) => {
			return {
				version: Token.UINT8.get(buf, off),
				flags: Token.UINT24_BE.get(buf, off + 1),
				nextItemID: Token.UINT32_BE.get(buf, off + 4)
			};
		}
	};
	/**
	* Base class for 'fixed' length atoms.
	* In some cases these atoms are longer then the sum of the described fields.
	* Issue: https://github.com/Borewit/music-metadata/issues/120
	*/
	var FixedLengthAtom = class {
		/**
		*
		* @param {number} len Length as specified in the size field
		* @param {number} expLen Total length of sum of specified fields in the standard
		*/
		constructor(len, expLen, atomId) {
			this.len = len;
			if (len < expLen) throw new Error(`Atom ${atomId} expected to be ${expLen}, but specifies ${len} bytes long.`);
			else if (len > expLen) debug(`Warning: atom ${atomId} expected to be ${expLen}, but was actually ${len} bytes long.`);
		}
	};
	exports.FixedLengthAtom = FixedLengthAtom;
	/**
	* Timestamp stored in seconds since Mac Epoch (1 January 1904)
	*/
	var SecondsSinceMacEpoch = {
		len: 4,
		get: (buf, off) => {
			const secondsSinceUnixEpoch = Token.UINT32_BE.get(buf, off) - 2082844800;
			return /* @__PURE__ */ new Date(secondsSinceUnixEpoch * 1e3);
		}
	};
	/**
	* Token: Media Header Atom
	* Ref:
	* - https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-SW34
	* - https://wiki.multimedia.cx/index.php/QuickTime_container#mdhd
	*/
	var MdhdAtom = class extends FixedLengthAtom {
		constructor(len) {
			super(len, 24, "mdhd");
			this.len = len;
		}
		get(buf, off) {
			return {
				version: Token.UINT8.get(buf, off + 0),
				flags: Token.UINT24_BE.get(buf, off + 1),
				creationTime: SecondsSinceMacEpoch.get(buf, off + 4),
				modificationTime: SecondsSinceMacEpoch.get(buf, off + 8),
				timeScale: Token.UINT32_BE.get(buf, off + 12),
				duration: Token.UINT32_BE.get(buf, off + 16),
				language: Token.UINT16_BE.get(buf, off + 20),
				quality: Token.UINT16_BE.get(buf, off + 22)
			};
		}
	};
	exports.MdhdAtom = MdhdAtom;
	/**
	* Token: Movie Header Atom
	*/
	var MvhdAtom = class extends FixedLengthAtom {
		constructor(len) {
			super(len, 100, "mvhd");
			this.len = len;
		}
		get(buf, off) {
			return {
				version: Token.UINT8.get(buf, off),
				flags: Token.UINT24_BE.get(buf, off + 1),
				creationTime: SecondsSinceMacEpoch.get(buf, off + 4),
				modificationTime: SecondsSinceMacEpoch.get(buf, off + 8),
				timeScale: Token.UINT32_BE.get(buf, off + 12),
				duration: Token.UINT32_BE.get(buf, off + 16),
				preferredRate: Token.UINT32_BE.get(buf, off + 20),
				preferredVolume: Token.UINT16_BE.get(buf, off + 24),
				previewTime: Token.UINT32_BE.get(buf, off + 72),
				previewDuration: Token.UINT32_BE.get(buf, off + 76),
				posterTime: Token.UINT32_BE.get(buf, off + 80),
				selectionTime: Token.UINT32_BE.get(buf, off + 84),
				selectionDuration: Token.UINT32_BE.get(buf, off + 88),
				currentTime: Token.UINT32_BE.get(buf, off + 92),
				nextTrackID: Token.UINT32_BE.get(buf, off + 96)
			};
		}
	};
	exports.MvhdAtom = MvhdAtom;
	/**
	* Data Atom Structure
	*/
	var DataAtom = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			return {
				type: {
					set: Token.UINT8.get(buf, off + 0),
					type: Token.UINT24_BE.get(buf, off + 1)
				},
				locale: Token.UINT24_BE.get(buf, off + 4),
				value: Buffer.from(new Token.Uint8ArrayType(this.len - 8).get(buf, off + 8))
			};
		}
	};
	exports.DataAtom = DataAtom;
	/**
	* Data Atom Structure
	* Ref: https://developer.apple.com/library/content/documentation/QuickTime/QTFF/Metadata/Metadata.html#//apple_ref/doc/uid/TP40000939-CH1-SW31
	*/
	var NameAtom = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			return {
				version: Token.UINT8.get(buf, off),
				flags: Token.UINT24_BE.get(buf, off + 1),
				name: new Token.StringType(this.len - 4, "utf-8").get(buf, off + 4)
			};
		}
	};
	exports.NameAtom = NameAtom;
	/**
	* Track Header Atoms structure
	* Ref: https://developer.apple.com/library/content/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25550
	*/
	var TrackHeaderAtom = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			return {
				version: Token.UINT8.get(buf, off),
				flags: Token.UINT24_BE.get(buf, off + 1),
				creationTime: SecondsSinceMacEpoch.get(buf, off + 4),
				modificationTime: SecondsSinceMacEpoch.get(buf, off + 8),
				trackId: Token.UINT32_BE.get(buf, off + 12),
				duration: Token.UINT32_BE.get(buf, off + 20),
				layer: Token.UINT16_BE.get(buf, off + 24),
				alternateGroup: Token.UINT16_BE.get(buf, off + 26),
				volume: Token.UINT16_BE.get(buf, off + 28)
			};
		}
	};
	exports.TrackHeaderAtom = TrackHeaderAtom;
	/**
	* Atom: Sample Description Atom ('stsd')
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25691
	*/
	var stsdHeader = {
		len: 8,
		get: (buf, off) => {
			return {
				version: Token.UINT8.get(buf, off),
				flags: Token.UINT24_BE.get(buf, off + 1),
				numberOfEntries: Token.UINT32_BE.get(buf, off + 4)
			};
		}
	};
	/**
	* Atom: Sample Description Atom ('stsd')
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25691
	*/
	var SampleDescriptionTable = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			return {
				dataFormat: FourCC_1.FourCcToken.get(buf, off),
				dataReferenceIndex: Token.UINT16_BE.get(buf, off + 10),
				description: new Token.Uint8ArrayType(this.len - 12).get(buf, off + 12)
			};
		}
	};
	/**
	* Atom: Sample-description Atom ('stsd')
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25691
	*/
	var StsdAtom = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			const header = stsdHeader.get(buf, off);
			off += stsdHeader.len;
			const table = [];
			for (let n = 0; n < header.numberOfEntries; ++n) {
				const size = Token.UINT32_BE.get(buf, off);
				off += Token.UINT32_BE.len;
				table.push(new SampleDescriptionTable(size).get(buf, off));
				off += size;
			}
			return {
				header,
				table
			};
		}
	};
	exports.StsdAtom = StsdAtom;
	/**
	* Common Sound Sample Description (version & revision)
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap3/qtff3.html#//apple_ref/doc/uid/TP40000939-CH205-57317
	*/
	exports.SoundSampleDescriptionVersion = {
		len: 8,
		get(buf, off) {
			return {
				version: Token.INT16_BE.get(buf, off),
				revision: Token.INT16_BE.get(buf, off + 2),
				vendor: Token.INT32_BE.get(buf, off + 4)
			};
		}
	};
	/**
	* Sound Sample Description (Version 0)
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap3/qtff3.html#//apple_ref/doc/uid/TP40000939-CH205-130736
	*/
	exports.SoundSampleDescriptionV0 = {
		len: 12,
		get(buf, off) {
			return {
				numAudioChannels: Token.INT16_BE.get(buf, off + 0),
				sampleSize: Token.INT16_BE.get(buf, off + 2),
				compressionId: Token.INT16_BE.get(buf, off + 4),
				packetSize: Token.INT16_BE.get(buf, off + 6),
				sampleRate: Token.UINT16_BE.get(buf, off + 8) + Token.UINT16_BE.get(buf, off + 10) / 1e4
			};
		}
	};
	var SimpleTableAtom = class {
		constructor(len, token) {
			this.len = len;
			this.token = token;
		}
		get(buf, off) {
			const nrOfEntries = Token.INT32_BE.get(buf, off + 4);
			return {
				version: Token.INT8.get(buf, off + 0),
				flags: Token.INT24_BE.get(buf, off + 1),
				numberOfEntries: nrOfEntries,
				entries: readTokenTable(buf, this.token, off + 8, this.len - 8, nrOfEntries)
			};
		}
	};
	exports.TimeToSampleToken = {
		len: 8,
		get(buf, off) {
			return {
				count: Token.INT32_BE.get(buf, off + 0),
				duration: Token.INT32_BE.get(buf, off + 4)
			};
		}
	};
	/**
	* Time-to-sample('stts') atom.
	* Store duration information for a media’s samples.
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25696
	*/
	var SttsAtom = class extends SimpleTableAtom {
		constructor(len) {
			super(len, exports.TimeToSampleToken);
			this.len = len;
		}
	};
	exports.SttsAtom = SttsAtom;
	exports.SampleToChunkToken = {
		len: 12,
		get(buf, off) {
			return {
				firstChunk: Token.INT32_BE.get(buf, off),
				samplesPerChunk: Token.INT32_BE.get(buf, off + 4),
				sampleDescriptionId: Token.INT32_BE.get(buf, off + 8)
			};
		}
	};
	/**
	* Sample-to-Chunk ('stsc') atom interface
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25706
	*/
	var StscAtom = class extends SimpleTableAtom {
		constructor(len) {
			super(len, exports.SampleToChunkToken);
			this.len = len;
		}
	};
	exports.StscAtom = StscAtom;
	/**
	* Sample-size ('stsz') atom
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25710
	*/
	var StszAtom = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			const nrOfEntries = Token.INT32_BE.get(buf, off + 8);
			return {
				version: Token.INT8.get(buf, off),
				flags: Token.INT24_BE.get(buf, off + 1),
				sampleSize: Token.INT32_BE.get(buf, off + 4),
				numberOfEntries: nrOfEntries,
				entries: readTokenTable(buf, Token.INT32_BE, off + 12, this.len - 12, nrOfEntries)
			};
		}
	};
	exports.StszAtom = StszAtom;
	/**
	* Chunk offset atom, 'stco'
	* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25715
	*/
	var StcoAtom = class extends SimpleTableAtom {
		constructor(len) {
			super(len, Token.INT32_BE);
			this.len = len;
		}
	};
	exports.StcoAtom = StcoAtom;
	/**
	* Token used to decode text-track from 'mdat' atom (raw data stream)
	*/
	var ChapterText = class {
		constructor(len) {
			this.len = len;
		}
		get(buf, off) {
			const titleLen = Token.INT16_BE.get(buf, off + 0);
			return new Token.StringType(titleLen, "utf-8").get(buf, off + 2);
		}
	};
	exports.ChapterText = ChapterText;
	function readTokenTable(buf, token, off, remainingLen, numberOfEntries) {
		debug(`remainingLen=${remainingLen}, numberOfEntries=${numberOfEntries} * token-len=${token.len}`);
		if (remainingLen === 0) return [];
		if (remainingLen !== numberOfEntries * token.len) throw new Error("mismatch number-of-entries with remaining atom-length");
		const entries = [];
		for (let n = 0; n < numberOfEntries; ++n) {
			entries.push(token.get(buf, off));
			off += token.len;
		}
		return entries;
	}
}));
//#endregion
//#region node_modules/music-metadata/lib/mp4/Atom.js
var require_Atom = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.Atom = void 0;
	var debug_1 = require_browser$3();
	var AtomToken = require_AtomToken();
	var debug = (0, debug_1.default)("music-metadata:parser:MP4:Atom");
	exports.Atom = class Atom {
		static async readAtom(tokenizer, dataHandler, parent, remaining) {
			const offset = tokenizer.position;
			const header = await tokenizer.readToken(AtomToken.Header);
			if (header.length === BigInt(1)) header.length = await tokenizer.readToken(AtomToken.ExtendedSize);
			const atomBean = new Atom(header, header.length === BigInt(1), parent);
			const payloadLength = atomBean.getPayloadLength(remaining);
			debug(`parse atom name=${atomBean.atomPath}, extended=${atomBean.extended}, offset=${offset}, len=${atomBean.header.length}`);
			await atomBean.readData(tokenizer, dataHandler, payloadLength);
			return atomBean;
		}
		constructor(header, extended, parent) {
			this.header = header;
			this.extended = extended;
			this.parent = parent;
			this.children = [];
			this.atomPath = (this.parent ? this.parent.atomPath + "." : "") + this.header.name;
		}
		getHeaderLength() {
			return this.extended ? 16 : 8;
		}
		getPayloadLength(remaining) {
			return (this.header.length === BigInt(0) ? remaining : Number(this.header.length)) - this.getHeaderLength();
		}
		async readAtoms(tokenizer, dataHandler, size) {
			while (size > 0) {
				const atomBean = await Atom.readAtom(tokenizer, dataHandler, this, size);
				this.children.push(atomBean);
				size -= atomBean.header.length === BigInt(0) ? size : Number(atomBean.header.length);
			}
		}
		async readData(tokenizer, dataHandler, remaining) {
			switch (this.header.name) {
				case "moov":
				case "udta":
				case "trak":
				case "mdia":
				case "minf":
				case "stbl":
				case "<id>":
				case "ilst":
				case "tref": return this.readAtoms(tokenizer, dataHandler, this.getPayloadLength(remaining));
				case "meta":
					const paddingLength = (await tokenizer.peekToken(AtomToken.Header)).name === "hdlr" ? 0 : 4;
					await tokenizer.ignore(paddingLength);
					return this.readAtoms(tokenizer, dataHandler, this.getPayloadLength(remaining) - paddingLength);
				default: return dataHandler(this, remaining);
			}
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/mp4/MP4Parser.js
var require_MP4Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MP4Parser = void 0;
	var debug_1 = require_browser$3();
	var Token = require_lib$2();
	var BasicParser_1 = require_BasicParser();
	var ID3v1Parser_1 = require_ID3v1Parser();
	var type_1 = require_type();
	var Atom_1 = require_Atom();
	var AtomToken = require_AtomToken();
	var debug = (0, debug_1.default)("music-metadata:parser:MP4");
	var tagFormat = "iTunes";
	var encoderDict = {
		raw: {
			lossy: false,
			format: "raw"
		},
		MAC3: {
			lossy: true,
			format: "MACE 3:1"
		},
		MAC6: {
			lossy: true,
			format: "MACE 6:1"
		},
		ima4: {
			lossy: true,
			format: "IMA 4:1"
		},
		ulaw: {
			lossy: true,
			format: "uLaw 2:1"
		},
		alaw: {
			lossy: true,
			format: "uLaw 2:1"
		},
		Qclp: {
			lossy: true,
			format: "QUALCOMM PureVoice"
		},
		".mp3": {
			lossy: true,
			format: "MPEG-1 layer 3"
		},
		alac: {
			lossy: false,
			format: "ALAC"
		},
		"ac-3": {
			lossy: true,
			format: "AC-3"
		},
		mp4a: {
			lossy: true,
			format: "MPEG-4/AAC"
		},
		mp4s: {
			lossy: true,
			format: "MP4S"
		},
		c608: {
			lossy: true,
			format: "CEA-608"
		},
		c708: {
			lossy: true,
			format: "CEA-708"
		}
	};
	function distinct(value, index, self) {
		return self.indexOf(value) === index;
	}
	exports.MP4Parser = class MP4Parser extends BasicParser_1.BasicParser {
		constructor() {
			super(...arguments);
			this.atomParsers = {
				/**
				* Parse movie header (mvhd) atom
				* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-56313
				*/
				mvhd: async (len) => {
					const mvhd = await this.tokenizer.readToken(new AtomToken.MvhdAtom(len));
					this.metadata.setFormat("creationTime", mvhd.creationTime);
					this.metadata.setFormat("modificationTime", mvhd.modificationTime);
				},
				/**
				* Parse media header (mdhd) atom
				* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap2/qtff2.html#//apple_ref/doc/uid/TP40000939-CH204-25615
				*/
				mdhd: async (len) => {
					const mdhd_data = await this.tokenizer.readToken(new AtomToken.MdhdAtom(len));
					const td = this.getTrackDescription();
					td.creationTime = mdhd_data.creationTime;
					td.modificationTime = mdhd_data.modificationTime;
					td.timeScale = mdhd_data.timeScale;
					td.duration = mdhd_data.duration;
				},
				chap: async (len) => {
					const td = this.getTrackDescription();
					const trackIds = [];
					while (len >= Token.UINT32_BE.len) {
						trackIds.push(await this.tokenizer.readNumber(Token.UINT32_BE));
						len -= Token.UINT32_BE.len;
					}
					td.chapterList = trackIds;
				},
				tkhd: async (len) => {
					const track = await this.tokenizer.readToken(new AtomToken.TrackHeaderAtom(len));
					this.tracks.push(track);
				},
				/**
				* Parse mdat atom.
				* Will scan for chapters
				*/
				mdat: async (len) => {
					this.audioLengthInBytes = len;
					this.calculateBitRate();
					if (this.options.includeChapters) {
						const trackWithChapters = this.tracks.filter((track) => track.chapterList);
						if (trackWithChapters.length === 1) {
							const chapterTrackIds = trackWithChapters[0].chapterList;
							const chapterTracks = this.tracks.filter((track) => chapterTrackIds.indexOf(track.trackId) !== -1);
							if (chapterTracks.length === 1) return this.parseChapterTrack(chapterTracks[0], trackWithChapters[0], len);
						}
					}
					await this.tokenizer.ignore(len);
				},
				ftyp: async (len) => {
					const types = [];
					while (len > 0) {
						const ftype = await this.tokenizer.readToken(AtomToken.ftyp);
						len -= AtomToken.ftyp.len;
						const value = ftype.type.replace(/\W/g, "");
						if (value.length > 0) types.push(value);
					}
					debug(`ftyp: ${types.join("/")}`);
					const x = types.filter(distinct).join("/");
					this.metadata.setFormat("container", x);
				},
				/**
				* Parse sample description atom
				*/
				stsd: async (len) => {
					const stsd = await this.tokenizer.readToken(new AtomToken.StsdAtom(len));
					const trackDescription = this.getTrackDescription();
					trackDescription.soundSampleDescription = stsd.table.map((dfEntry) => this.parseSoundSampleDescription(dfEntry));
				},
				/**
				* sample-to-Chunk Atoms
				*/
				stsc: async (len) => {
					const stsc = await this.tokenizer.readToken(new AtomToken.StscAtom(len));
					this.getTrackDescription().sampleToChunkTable = stsc.entries;
				},
				/**
				* time-to-sample table
				*/
				stts: async (len) => {
					const stts = await this.tokenizer.readToken(new AtomToken.SttsAtom(len));
					this.getTrackDescription().timeToSampleTable = stts.entries;
				},
				/**
				* Parse sample-sizes atom ('stsz')
				*/
				stsz: async (len) => {
					const stsz = await this.tokenizer.readToken(new AtomToken.StszAtom(len));
					const td = this.getTrackDescription();
					td.sampleSize = stsz.sampleSize;
					td.sampleSizeTable = stsz.entries;
				},
				/**
				* Parse chunk-offset atom ('stco')
				*/
				stco: async (len) => {
					const stco = await this.tokenizer.readToken(new AtomToken.StcoAtom(len));
					this.getTrackDescription().chunkOffsetTable = stco.entries;
				},
				date: async (len) => {
					const date = await this.tokenizer.readToken(new Token.StringType(len, "utf-8"));
					this.addTag("date", date);
				}
			};
		}
		static read_BE_Integer(array, signed) {
			const integerType = (signed ? "INT" : "UINT") + array.length * 8 + (array.length > 1 ? "_BE" : "");
			const token = Token[integerType];
			if (!token) throw new Error("Token for integer type not found: \"" + integerType + "\"");
			return Number(token.get(array, 0));
		}
		async parse() {
			this.tracks = [];
			let remainingFileSize = this.tokenizer.fileInfo.size;
			while (!this.tokenizer.fileInfo.size || remainingFileSize > 0) {
				try {
					if ((await this.tokenizer.peekToken(AtomToken.Header)).name === "\0\0\0\0") {
						const errMsg = `Error at offset=${this.tokenizer.position}: box.id=0`;
						debug(errMsg);
						this.addWarning(errMsg);
						break;
					}
				} catch (error) {
					const errMsg = `Error at offset=${this.tokenizer.position}: ${error.message}`;
					debug(errMsg);
					this.addWarning(errMsg);
					break;
				}
				const rootAtom = await Atom_1.Atom.readAtom(this.tokenizer, (atom, remaining) => this.handleAtom(atom, remaining), null, remainingFileSize);
				remainingFileSize -= rootAtom.header.length === BigInt(0) ? remainingFileSize : Number(rootAtom.header.length);
			}
			const formatList = [];
			this.tracks.forEach((track) => {
				const trackFormats = [];
				track.soundSampleDescription.forEach((ssd) => {
					const streamInfo = {};
					const encoderInfo = encoderDict[ssd.dataFormat];
					if (encoderInfo) {
						trackFormats.push(encoderInfo.format);
						streamInfo.codecName = encoderInfo.format;
					} else streamInfo.codecName = `<${ssd.dataFormat}>`;
					if (ssd.description) {
						const { description } = ssd;
						if (description.sampleRate > 0) {
							streamInfo.type = type_1.TrackType.audio;
							streamInfo.audio = {
								samplingFrequency: description.sampleRate,
								bitDepth: description.sampleSize,
								channels: description.numAudioChannels
							};
						}
					}
					this.metadata.addStreamInfo(streamInfo);
				});
				if (trackFormats.length >= 1) formatList.push(trackFormats.join("/"));
			});
			if (formatList.length > 0) this.metadata.setFormat("codec", formatList.filter(distinct).join("+"));
			const audioTracks = this.tracks.filter((track) => {
				return track.soundSampleDescription.length >= 1 && track.soundSampleDescription[0].description && track.soundSampleDescription[0].description.numAudioChannels > 0;
			});
			if (audioTracks.length >= 1) {
				const audioTrack = audioTracks[0];
				if (audioTrack.timeScale > 0) {
					const duration = audioTrack.duration / audioTrack.timeScale;
					this.metadata.setFormat("duration", duration);
				}
				const ssd = audioTrack.soundSampleDescription[0];
				if (ssd.description) {
					this.metadata.setFormat("sampleRate", ssd.description.sampleRate);
					this.metadata.setFormat("bitsPerSample", ssd.description.sampleSize);
					this.metadata.setFormat("numberOfChannels", ssd.description.numAudioChannels);
					if (audioTrack.timeScale === 0 && audioTrack.timeToSampleTable.length > 0) {
						const duration = audioTrack.timeToSampleTable.map((ttstEntry) => ttstEntry.count * ttstEntry.duration).reduce((total, sampleSize) => total + sampleSize) / ssd.description.sampleRate;
						this.metadata.setFormat("duration", duration);
					}
				}
				const encoderInfo = encoderDict[ssd.dataFormat];
				if (encoderInfo) this.metadata.setFormat("lossless", !encoderInfo.lossy);
				this.calculateBitRate();
			}
		}
		async handleAtom(atom, remaining) {
			if (atom.parent) switch (atom.parent.header.name) {
				case "ilst":
				case "<id>": return this.parseMetadataItemData(atom);
			}
			if (this.atomParsers[atom.header.name]) return this.atomParsers[atom.header.name](remaining);
			else {
				debug(`No parser for atom path=${atom.atomPath}, payload-len=${remaining}, ignoring atom`);
				await this.tokenizer.ignore(remaining);
			}
		}
		getTrackDescription() {
			return this.tracks[this.tracks.length - 1];
		}
		calculateBitRate() {
			if (this.audioLengthInBytes && this.metadata.format.duration) this.metadata.setFormat("bitrate", 8 * this.audioLengthInBytes / this.metadata.format.duration);
		}
		addTag(id, value) {
			this.metadata.addTag(tagFormat, id, value);
		}
		addWarning(message) {
			debug("Warning: " + message);
			this.metadata.addWarning(message);
		}
		/**
		* Parse data of Meta-item-list-atom (item of 'ilst' atom)
		* @param metaAtom
		* Ref: https://developer.apple.com/library/content/documentation/QuickTime/QTFF/Metadata/Metadata.html#//apple_ref/doc/uid/TP40000939-CH1-SW8
		*/
		parseMetadataItemData(metaAtom) {
			let tagKey = metaAtom.header.name;
			return metaAtom.readAtoms(this.tokenizer, async (child, remaining) => {
				const payLoadLength = child.getPayloadLength(remaining);
				switch (child.header.name) {
					case "data": return this.parseValueAtom(tagKey, child);
					case "name":
					case "mean":
					case "rate":
						const name = await this.tokenizer.readToken(new AtomToken.NameAtom(payLoadLength));
						tagKey += ":" + name.name;
						break;
					default:
						const dataAtom = await this.tokenizer.readToken(new Token.BufferType(payLoadLength));
						this.addWarning("Unsupported meta-item: " + tagKey + "[" + child.header.name + "] => value=" + dataAtom.toString("hex") + " ascii=" + dataAtom.toString("ascii"));
				}
			}, metaAtom.getPayloadLength(0));
		}
		async parseValueAtom(tagKey, metaAtom) {
			const dataAtom = await this.tokenizer.readToken(new AtomToken.DataAtom(Number(metaAtom.header.length) - AtomToken.Header.len));
			if (dataAtom.type.set !== 0) throw new Error("Unsupported type-set != 0: " + dataAtom.type.set);
			switch (dataAtom.type.type) {
				case 0:
					switch (tagKey) {
						case "trkn":
						case "disk":
							const num = Token.UINT8.get(dataAtom.value, 3);
							const of = Token.UINT8.get(dataAtom.value, 5);
							this.addTag(tagKey, num + "/" + of);
							break;
						case "gnre":
							const genreInt = Token.UINT8.get(dataAtom.value, 1);
							const genreStr = ID3v1Parser_1.Genres[genreInt - 1];
							this.addTag(tagKey, genreStr);
							break;
						case "rate":
							const rate = dataAtom.value.toString("ascii");
							this.addTag(tagKey, rate);
							break;
						default: debug("unknown proprietary value type for: " + metaAtom.atomPath);
					}
					break;
				case 1:
				case 18:
					this.addTag(tagKey, dataAtom.value.toString("utf-8"));
					break;
				case 13:
					if (this.options.skipCovers) break;
					this.addTag(tagKey, {
						format: "image/jpeg",
						data: Buffer.from(dataAtom.value)
					});
					break;
				case 14:
					if (this.options.skipCovers) break;
					this.addTag(tagKey, {
						format: "image/png",
						data: Buffer.from(dataAtom.value)
					});
					break;
				case 21:
					this.addTag(tagKey, MP4Parser.read_BE_Integer(dataAtom.value, true));
					break;
				case 22:
					this.addTag(tagKey, MP4Parser.read_BE_Integer(dataAtom.value, false));
					break;
				case 65:
					this.addTag(tagKey, dataAtom.value.readInt8(0));
					break;
				case 66:
					this.addTag(tagKey, dataAtom.value.readInt16BE(0));
					break;
				case 67:
					this.addTag(tagKey, dataAtom.value.readInt32BE(0));
					break;
				default: this.addWarning(`atom key=${tagKey}, has unknown well-known-type (data-type): ${dataAtom.type.type}`);
			}
		}
		/**
		* @param sampleDescription
		* Ref: https://developer.apple.com/library/archive/documentation/QuickTime/QTFF/QTFFChap3/qtff3.html#//apple_ref/doc/uid/TP40000939-CH205-128916
		*/
		parseSoundSampleDescription(sampleDescription) {
			const ssd = {
				dataFormat: sampleDescription.dataFormat,
				dataReferenceIndex: sampleDescription.dataReferenceIndex
			};
			let offset = 0;
			const version = AtomToken.SoundSampleDescriptionVersion.get(sampleDescription.description, offset);
			offset += AtomToken.SoundSampleDescriptionVersion.len;
			if (version.version === 0 || version.version === 1) ssd.description = AtomToken.SoundSampleDescriptionV0.get(sampleDescription.description, offset);
			else debug(`Warning: sound-sample-description ${version} not implemented`);
			return ssd;
		}
		async parseChapterTrack(chapterTrack, track, len) {
			if (!chapterTrack.sampleSize) {
				if (chapterTrack.chunkOffsetTable.length !== chapterTrack.sampleSizeTable.length) throw new Error("Expected equal chunk-offset-table & sample-size-table length.");
			}
			const chapters = [];
			for (let i = 0; i < chapterTrack.chunkOffsetTable.length && len > 0; ++i) {
				const nextChunkLen = chapterTrack.chunkOffsetTable[i] - this.tokenizer.position;
				const sampleSize = chapterTrack.sampleSize > 0 ? chapterTrack.sampleSize : chapterTrack.sampleSizeTable[i];
				len -= nextChunkLen + sampleSize;
				if (len < 0) throw new Error("Chapter chunk exceeding token length");
				await this.tokenizer.ignore(nextChunkLen);
				const title = await this.tokenizer.readToken(new AtomToken.ChapterText(sampleSize));
				debug(`Chapter ${i + 1}: ${title}`);
				const chapter = {
					title,
					sampleOffset: this.findSampleOffset(track, this.tokenizer.position)
				};
				debug(`Chapter title=${chapter.title}, offset=${chapter.sampleOffset}/${this.tracks[0].duration}`);
				chapters.push(chapter);
			}
			this.metadata.setFormat("chapters", chapters);
			await this.tokenizer.ignore(len);
		}
		findSampleOffset(track, chapterOffset) {
			let totalDuration = 0;
			track.timeToSampleTable.forEach((e) => {
				totalDuration += e.count * e.duration;
			});
			debug(`Total duration=${totalDuration}`);
			let chunkIndex = 0;
			while (chunkIndex < track.chunkOffsetTable.length && track.chunkOffsetTable[chunkIndex] < chapterOffset) ++chunkIndex;
			return this.getChunkDuration(chunkIndex + 1, track);
		}
		getChunkDuration(chunkId, track) {
			let ttsi = 0;
			let ttsc = track.timeToSampleTable[ttsi].count;
			let ttsd = track.timeToSampleTable[ttsi].duration;
			let curChunkId = 1;
			let samplesPerChunk = this.getSamplesPerChunk(curChunkId, track.sampleToChunkTable);
			let totalDuration = 0;
			while (curChunkId < chunkId) {
				const nrOfSamples = Math.min(ttsc, samplesPerChunk);
				totalDuration += nrOfSamples * ttsd;
				ttsc -= nrOfSamples;
				samplesPerChunk -= nrOfSamples;
				if (samplesPerChunk === 0) {
					++curChunkId;
					samplesPerChunk = this.getSamplesPerChunk(curChunkId, track.sampleToChunkTable);
				} else {
					++ttsi;
					ttsc = track.timeToSampleTable[ttsi].count;
					ttsd = track.timeToSampleTable[ttsi].duration;
				}
			}
			return totalDuration;
		}
		getSamplesPerChunk(chunkId, stcTable) {
			for (let i = 0; i < stcTable.length - 1; ++i) if (chunkId >= stcTable[i].firstChunk && chunkId < stcTable[i + 1].firstChunk) return stcTable[i].samplesPerChunk;
			return stcTable[stcTable.length - 1].samplesPerChunk;
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/mpeg/ReplayGainDataFormat.js
var require_ReplayGainDataFormat = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ReplayGain = void 0;
	var common = require_Util();
	/**
	* https://github.com/Borewit/music-metadata/wiki/Replay-Gain-Data-Format#name-code
	*/
	var NameCode;
	(function(NameCode) {
		/**
		* not set
		*/
		NameCode[NameCode["not_set"] = 0] = "not_set";
		/**
		* Radio Gain Adjustment
		*/
		NameCode[NameCode["radio"] = 1] = "radio";
		/**
		* Audiophile Gain Adjustment
		*/
		NameCode[NameCode["audiophile"] = 2] = "audiophile";
	})(NameCode || (NameCode = {}));
	/**
	* https://github.com/Borewit/music-metadata/wiki/Replay-Gain-Data-Format#originator-code
	*/
	var ReplayGainOriginator;
	(function(ReplayGainOriginator) {
		/**
		* Replay Gain unspecified
		*/
		ReplayGainOriginator[ReplayGainOriginator["unspecified"] = 0] = "unspecified";
		/**
		* Replay Gain pre-set by artist/producer/mastering engineer
		*/
		ReplayGainOriginator[ReplayGainOriginator["engineer"] = 1] = "engineer";
		/**
		* Replay Gain set by user
		*/
		ReplayGainOriginator[ReplayGainOriginator["user"] = 2] = "user";
		/**
		* Replay Gain determined automatically, as described on this site
		*/
		ReplayGainOriginator[ReplayGainOriginator["automatic"] = 3] = "automatic";
		/**
		* Set by simple RMS average
		*/
		ReplayGainOriginator[ReplayGainOriginator["rms_average"] = 4] = "rms_average";
	})(ReplayGainOriginator || (ReplayGainOriginator = {}));
	/**
	* Replay Gain Data Format
	*
	* https://github.com/Borewit/music-metadata/wiki/Replay-Gain-Data-Format
	*/
	exports.ReplayGain = {
		len: 2,
		get: (buf, off) => {
			const gain_type = common.getBitAllignedNumber(buf, off, 0, 3);
			const sign = common.getBitAllignedNumber(buf, off, 6, 1);
			const gain_adj = common.getBitAllignedNumber(buf, off, 7, 9) / 10;
			if (gain_type > 0) return {
				type: common.getBitAllignedNumber(buf, off, 0, 3),
				origin: common.getBitAllignedNumber(buf, off, 3, 3),
				adjustment: sign ? -gain_adj : gain_adj
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/mpeg/ExtendedLameHeader.js
var require_ExtendedLameHeader = /* @__PURE__ */ __commonJSMin(((exports) => {
	/**
	* Extended Lame Header
	*/
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ExtendedLameHeader = void 0;
	var Token = require_lib$2();
	var common = require_Util();
	var ReplayGainDataFormat_1 = require_ReplayGainDataFormat();
	/**
	* Info Tag
	* @link http://gabriel.mp3-tech.org/mp3infotag.html
	* @link https://github.com/quodlibet/mutagen/blob/abd58ee58772224334a18817c3fb31103572f70e/mutagen/mp3/_util.py#L112
	*/
	exports.ExtendedLameHeader = {
		len: 27,
		get: (buf, off) => {
			const track_peak = Token.UINT32_BE.get(buf, off + 2);
			return {
				revision: common.getBitAllignedNumber(buf, off, 0, 4),
				vbr_method: common.getBitAllignedNumber(buf, off, 4, 4),
				lowpass_filter: 100 * Token.UINT8.get(buf, off + 1),
				track_peak: track_peak === 0 ? void 0 : track_peak / Math.pow(2, 23),
				track_gain: ReplayGainDataFormat_1.ReplayGain.get(buf, 6),
				album_gain: ReplayGainDataFormat_1.ReplayGain.get(buf, 8),
				music_length: Token.UINT32_BE.get(buf, off + 20),
				music_crc: Token.UINT8.get(buf, off + 24),
				header_crc: Token.UINT16_BE.get(buf, off + 24)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/mpeg/XingTag.js
var require_XingTag = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.readXingHeader = exports.XingHeaderFlags = exports.LameEncoderVersion = exports.InfoTagHeaderTag = void 0;
	var Token = require_lib$2();
	var util = require_Util();
	var ExtendedLameHeader_1 = require_ExtendedLameHeader();
	/**
	* Info Tag: Xing, LAME
	*/
	exports.InfoTagHeaderTag = new Token.StringType(4, "ascii");
	/**
	* LAME TAG value
	* Did not find any official documentation for this
	* Value e.g.: "3.98.4"
	*/
	exports.LameEncoderVersion = new Token.StringType(6, "ascii");
	/**
	* Info Tag
	* Ref: http://gabriel.mp3-tech.org/mp3infotag.html
	*/
	exports.XingHeaderFlags = {
		len: 4,
		get: (buf, off) => {
			return {
				frames: util.isBitSet(buf, off, 31),
				bytes: util.isBitSet(buf, off, 30),
				toc: util.isBitSet(buf, off, 29),
				vbrScale: util.isBitSet(buf, off, 28)
			};
		}
	};
	async function readXingHeader(tokenizer) {
		const flags = await tokenizer.readToken(exports.XingHeaderFlags);
		const xingInfoTag = {};
		if (flags.frames) xingInfoTag.numFrames = await tokenizer.readToken(Token.UINT32_BE);
		if (flags.bytes) xingInfoTag.streamSize = await tokenizer.readToken(Token.UINT32_BE);
		if (flags.toc) {
			xingInfoTag.toc = Buffer.alloc(100);
			await tokenizer.readBuffer(xingInfoTag.toc);
		}
		if (flags.vbrScale) xingInfoTag.vbrScale = await tokenizer.readToken(Token.UINT32_BE);
		if (await tokenizer.peekToken(new Token.StringType(4, "ascii")) === "LAME") {
			await tokenizer.ignore(4);
			xingInfoTag.lame = { version: await tokenizer.readToken(new Token.StringType(5, "ascii")) };
			if (xingInfoTag.lame.version.match(/\d+.\d+/g)) {
				const version = xingInfoTag.lame.version.match(/\d+.\d+/g)[0].split(".").map((n) => parseInt(n, 10));
				if (version[0] >= 3 && version[1] >= 90) xingInfoTag.lame.extended = await tokenizer.readToken(ExtendedLameHeader_1.ExtendedLameHeader);
			}
		}
		return xingInfoTag;
	}
	exports.readXingHeader = readXingHeader;
}));
//#endregion
//#region node_modules/music-metadata/lib/mpeg/MpegParser.js
var require_MpegParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MpegParser = void 0;
	var Token = require_lib$2();
	var core_1 = require_core$2();
	var debug_1 = require_browser$3();
	var common = require_Util();
	var AbstractID3Parser_1 = require_AbstractID3Parser();
	var XingTag_1 = require_XingTag();
	var debug = (0, debug_1.default)("music-metadata:parser:mpeg");
	/**
	* Cache buffer size used for searching synchronization preabmle
	*/
	var maxPeekLen = 1024;
	/**
	* MPEG-4 Audio definitions
	* Ref:  https://wiki.multimedia.cx/index.php/MPEG-4_Audio
	*/
	var MPEG4 = {
		/**
		* Audio Object Types
		*/
		AudioObjectTypes: [
			"AAC Main",
			"AAC LC",
			"AAC SSR",
			"AAC LTP"
		],
		/**
		* Sampling Frequencies
		* https://wiki.multimedia.cx/index.php/MPEG-4_Audio#Sampling_Frequencies
		*/
		SamplingFrequencies: [
			96e3,
			88200,
			64e3,
			48e3,
			44100,
			32e3,
			24e3,
			22050,
			16e3,
			12e3,
			11025,
			8e3,
			7350,
			void 0,
			void 0,
			-1
		]
	};
	var MPEG4_ChannelConfigurations = [
		void 0,
		["front-center"],
		["front-left", "front-right"],
		[
			"front-center",
			"front-left",
			"front-right"
		],
		[
			"front-center",
			"front-left",
			"front-right",
			"back-center"
		],
		[
			"front-center",
			"front-left",
			"front-right",
			"back-left",
			"back-right"
		],
		[
			"front-center",
			"front-left",
			"front-right",
			"back-left",
			"back-right",
			"LFE-channel"
		],
		[
			"front-center",
			"front-left",
			"front-right",
			"side-left",
			"side-right",
			"back-left",
			"back-right",
			"LFE-channel"
		]
	];
	/**
	* MPEG Audio Layer I/II/III frame header
	* Ref: https://www.mp3-tech.org/programmer/frame_header.html
	* Bit layout: AAAAAAAA AAABBCCD EEEEFFGH IIJJKLMM
	* Ref: https://wiki.multimedia.cx/index.php/ADTS
	*/
	var MpegFrameHeader = class MpegFrameHeader {
		constructor(buf, off) {
			this.versionIndex = common.getBitAllignedNumber(buf, off + 1, 3, 2);
			this.layer = MpegFrameHeader.LayerDescription[common.getBitAllignedNumber(buf, off + 1, 5, 2)];
			if (this.versionIndex > 1 && this.layer === 0) this.parseAdtsHeader(buf, off);
			else this.parseMpegHeader(buf, off);
			this.isProtectedByCRC = !common.isBitSet(buf, off + 1, 7);
		}
		calcDuration(numFrames) {
			return numFrames * this.calcSamplesPerFrame() / this.samplingRate;
		}
		calcSamplesPerFrame() {
			return MpegFrameHeader.samplesInFrameTable[this.version === 1 ? 0 : 1][this.layer];
		}
		calculateSideInfoLength() {
			if (this.layer !== 3) return 2;
			if (this.channelModeIndex === 3) {
				if (this.version === 1) return 17;
				else if (this.version === 2 || this.version === 2.5) return 9;
			} else if (this.version === 1) return 32;
			else if (this.version === 2 || this.version === 2.5) return 17;
		}
		calcSlotSize() {
			return [
				null,
				4,
				1,
				1
			][this.layer];
		}
		parseMpegHeader(buf, off) {
			this.container = "MPEG";
			this.bitrateIndex = common.getBitAllignedNumber(buf, off + 2, 0, 4);
			this.sampRateFreqIndex = common.getBitAllignedNumber(buf, off + 2, 4, 2);
			this.padding = common.isBitSet(buf, off + 2, 6);
			this.privateBit = common.isBitSet(buf, off + 2, 7);
			this.channelModeIndex = common.getBitAllignedNumber(buf, off + 3, 0, 2);
			this.modeExtension = common.getBitAllignedNumber(buf, off + 3, 2, 2);
			this.isCopyrighted = common.isBitSet(buf, off + 3, 4);
			this.isOriginalMedia = common.isBitSet(buf, off + 3, 5);
			this.emphasis = common.getBitAllignedNumber(buf, off + 3, 7, 2);
			this.version = MpegFrameHeader.VersionID[this.versionIndex];
			this.channelMode = MpegFrameHeader.ChannelMode[this.channelModeIndex];
			this.codec = `MPEG ${this.version} Layer ${this.layer}`;
			const bitrateInKbps = this.calcBitrate();
			if (!bitrateInKbps) throw new Error("Cannot determine bit-rate");
			this.bitrate = bitrateInKbps * 1e3;
			this.samplingRate = this.calcSamplingRate();
			if (this.samplingRate == null) throw new Error("Cannot determine sampling-rate");
		}
		parseAdtsHeader(buf, off) {
			debug(`layer=0 => ADTS`);
			this.version = this.versionIndex === 2 ? 4 : 2;
			this.container = "ADTS/MPEG-" + this.version;
			const profileIndex = common.getBitAllignedNumber(buf, off + 2, 0, 2);
			this.codec = "AAC";
			this.codecProfile = MPEG4.AudioObjectTypes[profileIndex];
			debug(`MPEG-4 audio-codec=${this.codec}`);
			const samplingFrequencyIndex = common.getBitAllignedNumber(buf, off + 2, 2, 4);
			this.samplingRate = MPEG4.SamplingFrequencies[samplingFrequencyIndex];
			debug(`sampling-rate=${this.samplingRate}`);
			const channelIndex = common.getBitAllignedNumber(buf, off + 2, 7, 3);
			this.mp4ChannelConfig = MPEG4_ChannelConfigurations[channelIndex];
			debug(`channel-config=${this.mp4ChannelConfig.join("+")}`);
			this.frameLength = common.getBitAllignedNumber(buf, off + 3, 6, 2) << 11;
		}
		calcBitrate() {
			if (this.bitrateIndex === 0 || this.bitrateIndex === 15) return;
			const codecIndex = `${Math.floor(this.version)}${this.layer}`;
			return MpegFrameHeader.bitrate_index[this.bitrateIndex][codecIndex];
		}
		calcSamplingRate() {
			if (this.sampRateFreqIndex === 3) return null;
			return MpegFrameHeader.sampling_rate_freq_index[this.version][this.sampRateFreqIndex];
		}
	};
	MpegFrameHeader.SyncByte1 = 255;
	MpegFrameHeader.SyncByte2 = 224;
	MpegFrameHeader.VersionID = [
		2.5,
		null,
		2,
		1
	];
	MpegFrameHeader.LayerDescription = [
		0,
		3,
		2,
		1
	];
	MpegFrameHeader.ChannelMode = [
		"stereo",
		"joint_stereo",
		"dual_channel",
		"mono"
	];
	MpegFrameHeader.bitrate_index = {
		1: {
			11: 32,
			12: 32,
			13: 32,
			21: 32,
			22: 8,
			23: 8
		},
		2: {
			11: 64,
			12: 48,
			13: 40,
			21: 48,
			22: 16,
			23: 16
		},
		3: {
			11: 96,
			12: 56,
			13: 48,
			21: 56,
			22: 24,
			23: 24
		},
		4: {
			11: 128,
			12: 64,
			13: 56,
			21: 64,
			22: 32,
			23: 32
		},
		5: {
			11: 160,
			12: 80,
			13: 64,
			21: 80,
			22: 40,
			23: 40
		},
		6: {
			11: 192,
			12: 96,
			13: 80,
			21: 96,
			22: 48,
			23: 48
		},
		7: {
			11: 224,
			12: 112,
			13: 96,
			21: 112,
			22: 56,
			23: 56
		},
		8: {
			11: 256,
			12: 128,
			13: 112,
			21: 128,
			22: 64,
			23: 64
		},
		9: {
			11: 288,
			12: 160,
			13: 128,
			21: 144,
			22: 80,
			23: 80
		},
		10: {
			11: 320,
			12: 192,
			13: 160,
			21: 160,
			22: 96,
			23: 96
		},
		11: {
			11: 352,
			12: 224,
			13: 192,
			21: 176,
			22: 112,
			23: 112
		},
		12: {
			11: 384,
			12: 256,
			13: 224,
			21: 192,
			22: 128,
			23: 128
		},
		13: {
			11: 416,
			12: 320,
			13: 256,
			21: 224,
			22: 144,
			23: 144
		},
		14: {
			11: 448,
			12: 384,
			13: 320,
			21: 256,
			22: 160,
			23: 160
		}
	};
	MpegFrameHeader.sampling_rate_freq_index = {
		1: {
			0: 44100,
			1: 48e3,
			2: 32e3
		},
		2: {
			0: 22050,
			1: 24e3,
			2: 16e3
		},
		2.5: {
			0: 11025,
			1: 12e3,
			2: 8e3
		}
	};
	MpegFrameHeader.samplesInFrameTable = [[
		0,
		384,
		1152,
		1152
	], [
		0,
		384,
		1152,
		576
	]];
	/**
	* MPEG Audio Layer I/II/III
	*/
	var FrameHeader = {
		len: 4,
		get: (buf, off) => {
			return new MpegFrameHeader(buf, off);
		}
	};
	function getVbrCodecProfile(vbrScale) {
		return "V" + Math.floor((100 - vbrScale) / 10);
	}
	var MpegParser = class extends AbstractID3Parser_1.AbstractID3Parser {
		constructor() {
			super(...arguments);
			this.frameCount = 0;
			this.syncFrameCount = -1;
			this.countSkipFrameData = 0;
			this.totalDataLength = 0;
			this.bitrates = [];
			this.calculateEofDuration = false;
			this.buf_frame_header = Buffer.alloc(4);
			this.syncPeek = {
				buf: Buffer.alloc(maxPeekLen),
				len: 0
			};
		}
		/**
		* Called after ID3 headers have been parsed
		*/
		async postId3v2Parse() {
			this.metadata.setFormat("lossless", false);
			try {
				let quit = false;
				while (!quit) {
					await this.sync();
					quit = await this.parseCommonMpegHeader();
				}
			} catch (err) {
				if (err instanceof core_1.EndOfStreamError) {
					debug(`End-of-stream`);
					if (this.calculateEofDuration) {
						const numberOfSamples = this.frameCount * this.samplesPerFrame;
						this.metadata.setFormat("numberOfSamples", numberOfSamples);
						const duration = numberOfSamples / this.metadata.format.sampleRate;
						debug(`Calculate duration at EOF: ${duration} sec.`, duration);
						this.metadata.setFormat("duration", duration);
					}
				} else throw err;
			}
		}
		/**
		* Called after file has been fully parsed, this allows, if present, to exclude the ID3v1.1 header length
		*/
		finalize() {
			const format = this.metadata.format;
			const hasID3v1 = this.metadata.native.hasOwnProperty("ID3v1");
			if (format.duration && this.tokenizer.fileInfo.size) {
				const mpegSize = this.tokenizer.fileInfo.size - this.mpegOffset - (hasID3v1 ? 128 : 0);
				if (format.codecProfile && format.codecProfile[0] === "V") this.metadata.setFormat("bitrate", mpegSize * 8 / format.duration);
			} else if (this.tokenizer.fileInfo.size && format.codecProfile === "CBR") {
				const mpegSize = this.tokenizer.fileInfo.size - this.mpegOffset - (hasID3v1 ? 128 : 0);
				const numberOfSamples = Math.round(mpegSize / this.frame_size) * this.samplesPerFrame;
				this.metadata.setFormat("numberOfSamples", numberOfSamples);
				const duration = numberOfSamples / format.sampleRate;
				debug("Calculate CBR duration based on file size: %s", duration);
				this.metadata.setFormat("duration", duration);
			}
		}
		async sync() {
			let gotFirstSync = false;
			while (true) {
				let bo = 0;
				this.syncPeek.len = await this.tokenizer.peekBuffer(this.syncPeek.buf, {
					length: maxPeekLen,
					mayBeLess: true
				});
				if (this.syncPeek.len <= 163) throw new core_1.EndOfStreamError();
				while (true) if (gotFirstSync && (this.syncPeek.buf[bo] & 224) === 224) {
					this.buf_frame_header[0] = MpegFrameHeader.SyncByte1;
					this.buf_frame_header[1] = this.syncPeek.buf[bo];
					await this.tokenizer.ignore(bo);
					debug(`Sync at offset=${this.tokenizer.position - 1}, frameCount=${this.frameCount}`);
					if (this.syncFrameCount === this.frameCount) {
						debug(`Re-synced MPEG stream, frameCount=${this.frameCount}`);
						this.frameCount = 0;
						this.frame_size = 0;
					}
					this.syncFrameCount = this.frameCount;
					return;
				} else {
					gotFirstSync = false;
					bo = this.syncPeek.buf.indexOf(MpegFrameHeader.SyncByte1, bo);
					if (bo === -1) {
						if (this.syncPeek.len < this.syncPeek.buf.length) throw new core_1.EndOfStreamError();
						await this.tokenizer.ignore(this.syncPeek.len);
						break;
					} else {
						++bo;
						gotFirstSync = true;
					}
				}
			}
		}
		/**
		* Combined ADTS & MPEG (MP2 & MP3) header handling
		* @return {Promise<boolean>} true if parser should quit
		*/
		async parseCommonMpegHeader() {
			if (this.frameCount === 0) this.mpegOffset = this.tokenizer.position - 1;
			await this.tokenizer.peekBuffer(this.buf_frame_header, {
				offset: 1,
				length: 3
			});
			let header;
			try {
				header = FrameHeader.get(this.buf_frame_header, 0);
			} catch (err) {
				await this.tokenizer.ignore(1);
				this.metadata.addWarning("Parse error: " + err.message);
				return false;
			}
			await this.tokenizer.ignore(3);
			this.metadata.setFormat("container", header.container);
			this.metadata.setFormat("codec", header.codec);
			this.metadata.setFormat("lossless", false);
			this.metadata.setFormat("sampleRate", header.samplingRate);
			this.frameCount++;
			return header.version >= 2 && header.layer === 0 ? this.parseAdts(header) : this.parseAudioFrameHeader(header);
		}
		/**
		* @return {Promise<boolean>} true if parser should quit
		*/
		async parseAudioFrameHeader(header) {
			this.metadata.setFormat("numberOfChannels", header.channelMode === "mono" ? 1 : 2);
			this.metadata.setFormat("bitrate", header.bitrate);
			if (this.frameCount < 20 * 1e4) debug("offset=%s MP%s bitrate=%s sample-rate=%s", this.tokenizer.position - 4, header.layer, header.bitrate, header.samplingRate);
			const slot_size = header.calcSlotSize();
			if (slot_size === null) throw new Error("invalid slot_size");
			const samples_per_frame = header.calcSamplesPerFrame();
			debug(`samples_per_frame=${samples_per_frame}`);
			const fsize = samples_per_frame / 8 * header.bitrate / header.samplingRate + (header.padding ? slot_size : 0);
			this.frame_size = Math.floor(fsize);
			this.audioFrameHeader = header;
			this.bitrates.push(header.bitrate);
			if (this.frameCount === 1) {
				this.offset = FrameHeader.len;
				await this.skipSideInformation();
				return false;
			}
			if (this.frameCount === 3) {
				if (this.areAllSame(this.bitrates)) {
					this.samplesPerFrame = samples_per_frame;
					this.metadata.setFormat("codecProfile", "CBR");
					if (this.tokenizer.fileInfo.size) return true;
				} else if (this.metadata.format.duration) return true;
				if (!this.options.duration) return true;
			}
			if (this.options.duration && this.frameCount === 4) {
				this.samplesPerFrame = samples_per_frame;
				this.calculateEofDuration = true;
			}
			this.offset = 4;
			if (header.isProtectedByCRC) {
				await this.parseCrc();
				return false;
			} else {
				await this.skipSideInformation();
				return false;
			}
		}
		async parseAdts(header) {
			const buf = Buffer.alloc(3);
			await this.tokenizer.readBuffer(buf);
			header.frameLength += common.getBitAllignedNumber(buf, 0, 0, 11);
			this.totalDataLength += header.frameLength;
			this.samplesPerFrame = 1024;
			const framesPerSec = header.samplingRate / this.samplesPerFrame;
			const bitrate = 8 * (this.frameCount === 0 ? 0 : this.totalDataLength / this.frameCount) * framesPerSec + .5;
			this.metadata.setFormat("bitrate", bitrate);
			debug(`frame-count=${this.frameCount}, size=${header.frameLength} bytes, bit-rate=${bitrate}`);
			await this.tokenizer.ignore(header.frameLength > 7 ? header.frameLength - 7 : 1);
			if (this.frameCount === 3) {
				this.metadata.setFormat("codecProfile", header.codecProfile);
				if (header.mp4ChannelConfig) this.metadata.setFormat("numberOfChannels", header.mp4ChannelConfig.length);
				if (this.options.duration) this.calculateEofDuration = true;
				else return true;
			}
			return false;
		}
		async parseCrc() {
			this.crc = await this.tokenizer.readNumber(Token.INT16_BE);
			this.offset += 2;
			return this.skipSideInformation();
		}
		async skipSideInformation() {
			const sideinfo_length = this.audioFrameHeader.calculateSideInfoLength();
			await this.tokenizer.readToken(new Token.Uint8ArrayType(sideinfo_length));
			this.offset += sideinfo_length;
			await this.readXtraInfoHeader();
		}
		async readXtraInfoHeader() {
			const headerTag = await this.tokenizer.readToken(XingTag_1.InfoTagHeaderTag);
			this.offset += XingTag_1.InfoTagHeaderTag.len;
			switch (headerTag) {
				case "Info":
					this.metadata.setFormat("codecProfile", "CBR");
					return this.readXingInfoHeader();
				case "Xing":
					const codecProfile = getVbrCodecProfile((await this.readXingInfoHeader()).vbrScale);
					this.metadata.setFormat("codecProfile", codecProfile);
					return null;
				case "Xtra": break;
				case "LAME":
					const version = await this.tokenizer.readToken(XingTag_1.LameEncoderVersion);
					if (this.frame_size >= this.offset + XingTag_1.LameEncoderVersion.len) {
						this.offset += XingTag_1.LameEncoderVersion.len;
						this.metadata.setFormat("tool", "LAME " + version);
						await this.skipFrameData(this.frame_size - this.offset);
						return null;
					} else {
						this.metadata.addWarning("Corrupt LAME header");
						break;
					}
			}
			const frameDataLeft = this.frame_size - this.offset;
			if (frameDataLeft < 0) this.metadata.addWarning("Frame " + this.frameCount + "corrupt: negative frameDataLeft");
			else await this.skipFrameData(frameDataLeft);
			return null;
		}
		/**
		* Ref: http://gabriel.mp3-tech.org/mp3infotag.html
		* @returns {Promise<string>}
		*/
		async readXingInfoHeader() {
			const offset = this.tokenizer.position;
			const infoTag = await (0, XingTag_1.readXingHeader)(this.tokenizer);
			this.offset += this.tokenizer.position - offset;
			if (infoTag.lame) {
				this.metadata.setFormat("tool", "LAME " + common.stripNulls(infoTag.lame.version));
				if (infoTag.lame.extended) {
					this.metadata.setFormat("trackPeakLevel", infoTag.lame.extended.track_peak);
					if (infoTag.lame.extended.track_gain) this.metadata.setFormat("trackGain", infoTag.lame.extended.track_gain.adjustment);
					if (infoTag.lame.extended.album_gain) this.metadata.setFormat("albumGain", infoTag.lame.extended.album_gain.adjustment);
					this.metadata.setFormat("duration", infoTag.lame.extended.music_length / 1e3);
				}
			}
			if (infoTag.streamSize) {
				const duration = this.audioFrameHeader.calcDuration(infoTag.numFrames);
				this.metadata.setFormat("duration", duration);
				debug("Get duration from Xing header: %s", this.metadata.format.duration);
				return infoTag;
			}
			const frameDataLeft = this.frame_size - this.offset;
			await this.skipFrameData(frameDataLeft);
			return infoTag;
		}
		async skipFrameData(frameDataLeft) {
			if (frameDataLeft < 0) throw new Error("frame-data-left cannot be negative");
			await this.tokenizer.ignore(frameDataLeft);
			this.countSkipFrameData += frameDataLeft;
		}
		areAllSame(array) {
			const first = array[0];
			return array.every((element) => {
				return element === first;
			});
		}
	};
	exports.MpegParser = MpegParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/musepack/sv8/StreamVersion8.js
var require_StreamVersion8 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.StreamReader = void 0;
	var Token = require_lib$2();
	var debug_1 = require_browser$3();
	var util = require_Util();
	var debug = (0, debug_1.default)("music-metadata:parser:musepack:sv8");
	var PacketKey = new Token.StringType(2, "binary");
	/**
	* Stream Header Packet part 1
	* Ref: http://trac.musepack.net/musepack/wiki/SV8Specification#StreamHeaderPacket
	*/
	var SH_part1 = {
		len: 5,
		get: (buf, off) => {
			return {
				crc: Token.UINT32_LE.get(buf, off),
				streamVersion: Token.UINT8.get(buf, off + 4)
			};
		}
	};
	/**
	* Stream Header Packet part 3
	* Ref: http://trac.musepack.net/musepack/wiki/SV8Specification#StreamHeaderPacket
	*/
	var SH_part3 = {
		len: 2,
		get: (buf, off) => {
			return {
				sampleFrequency: [
					44100,
					48e3,
					37800,
					32e3
				][util.getBitAllignedNumber(buf, off, 0, 3)],
				maxUsedBands: util.getBitAllignedNumber(buf, off, 3, 5),
				channelCount: util.getBitAllignedNumber(buf, off + 1, 0, 4) + 1,
				msUsed: util.isBitSet(buf, off + 1, 4),
				audioBlockFrames: util.getBitAllignedNumber(buf, off + 1, 5, 3)
			};
		}
	};
	var StreamReader = class {
		constructor(tokenizer) {
			this.tokenizer = tokenizer;
		}
		async readPacketHeader() {
			const key = await this.tokenizer.readToken(PacketKey);
			const size = await this.readVariableSizeField();
			return {
				key,
				payloadLength: size.value - 2 - size.len
			};
		}
		async readStreamHeader(size) {
			const streamHeader = {};
			debug(`Reading SH at offset=${this.tokenizer.position}`);
			const part1 = await this.tokenizer.readToken(SH_part1);
			size -= SH_part1.len;
			Object.assign(streamHeader, part1);
			debug(`SH.streamVersion = ${part1.streamVersion}`);
			const sampleCount = await this.readVariableSizeField();
			size -= sampleCount.len;
			streamHeader.sampleCount = sampleCount.value;
			const bs = await this.readVariableSizeField();
			size -= bs.len;
			streamHeader.beginningOfSilence = bs.value;
			const part3 = await this.tokenizer.readToken(SH_part3);
			size -= SH_part3.len;
			Object.assign(streamHeader, part3);
			await this.tokenizer.ignore(size);
			return streamHeader;
		}
		async readVariableSizeField(len = 1, hb = 0) {
			let n = await this.tokenizer.readNumber(Token.UINT8);
			if ((n & 128) === 0) return {
				len,
				value: hb + n
			};
			n &= 127;
			n += hb;
			return this.readVariableSizeField(len + 1, n << 7);
		}
	};
	exports.StreamReader = StreamReader;
}));
//#endregion
//#region node_modules/music-metadata/lib/musepack/sv8/MpcSv8Parser.js
var require_MpcSv8Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MpcSv8Parser = void 0;
	var debug_1 = require_browser$3();
	var BasicParser_1 = require_BasicParser();
	var APEv2Parser_1 = require_APEv2Parser();
	var FourCC_1 = require_FourCC();
	var SV8 = require_StreamVersion8();
	var debug = (0, debug_1.default)("music-metadata:parser:musepack");
	var MpcSv8Parser = class extends BasicParser_1.BasicParser {
		constructor() {
			super(...arguments);
			this.audioLength = 0;
		}
		async parse() {
			if (await this.tokenizer.readToken(FourCC_1.FourCcToken) !== "MPCK") throw new Error("Invalid Magic number");
			this.metadata.setFormat("container", "Musepack, SV8");
			return this.parsePacket();
		}
		async parsePacket() {
			const sv8reader = new SV8.StreamReader(this.tokenizer);
			do {
				const header = await sv8reader.readPacketHeader();
				debug(`packet-header key=${header.key}, payloadLength=${header.payloadLength}`);
				switch (header.key) {
					case "SH":
						const sh = await sv8reader.readStreamHeader(header.payloadLength);
						this.metadata.setFormat("numberOfSamples", sh.sampleCount);
						this.metadata.setFormat("sampleRate", sh.sampleFrequency);
						this.metadata.setFormat("duration", sh.sampleCount / sh.sampleFrequency);
						this.metadata.setFormat("numberOfChannels", sh.channelCount);
						break;
					case "AP":
						this.audioLength += header.payloadLength;
						await this.tokenizer.ignore(header.payloadLength);
						break;
					case "RG":
					case "EI":
					case "SO":
					case "ST":
					case "CT":
						await this.tokenizer.ignore(header.payloadLength);
						break;
					case "SE":
						this.metadata.setFormat("bitrate", this.audioLength * 8 / this.metadata.format.duration);
						return APEv2Parser_1.APEv2Parser.tryParseApeHeader(this.metadata, this.tokenizer, this.options);
					default: throw new Error(`Unexpected header: ${header.key}`);
				}
			} while (true);
		}
	};
	exports.MpcSv8Parser = MpcSv8Parser;
}));
//#endregion
//#region node_modules/music-metadata/lib/musepack/sv7/BitReader.js
var require_BitReader = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.BitReader = void 0;
	var Token = require_lib$2();
	var BitReader = class {
		constructor(tokenizer) {
			this.tokenizer = tokenizer;
			this.pos = 0;
			this.dword = void 0;
		}
		/**
		*
		* @param bits 1..30 bits
		*/
		async read(bits) {
			while (this.dword === void 0) this.dword = await this.tokenizer.readToken(Token.UINT32_LE);
			let out = this.dword;
			this.pos += bits;
			if (this.pos < 32) {
				out >>>= 32 - this.pos;
				return out & (1 << bits) - 1;
			} else {
				this.pos -= 32;
				if (this.pos === 0) {
					this.dword = void 0;
					return out & (1 << bits) - 1;
				} else {
					this.dword = await this.tokenizer.readToken(Token.UINT32_LE);
					if (this.pos) {
						out <<= this.pos;
						out |= this.dword >>> 32 - this.pos;
					}
					return out & (1 << bits) - 1;
				}
			}
		}
		async ignore(bits) {
			if (this.pos > 0) {
				const remaining = 32 - this.pos;
				this.dword = void 0;
				bits -= remaining;
				this.pos = 0;
			}
			const remainder = bits % 32;
			const numOfWords = (bits - remainder) / 32;
			await this.tokenizer.ignore(numOfWords * 4);
			return this.read(remainder);
		}
	};
	exports.BitReader = BitReader;
}));
//#endregion
//#region node_modules/music-metadata/lib/musepack/sv7/StreamVersion7.js
var require_StreamVersion7 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.Header = void 0;
	var Token = require_lib$2();
	var util = require_Util();
	/**
	* BASIC STRUCTURE
	*/
	exports.Header = {
		len: 24,
		get: (buf, off) => {
			const header = {
				signature: Buffer.from(buf).toString("latin1", off, off + 3),
				streamMinorVersion: util.getBitAllignedNumber(buf, off + 3, 0, 4),
				streamMajorVersion: util.getBitAllignedNumber(buf, off + 3, 4, 4),
				frameCount: Token.UINT32_LE.get(buf, off + 4),
				maxLevel: Token.UINT16_LE.get(buf, off + 8),
				sampleFrequency: [
					44100,
					48e3,
					37800,
					32e3
				][util.getBitAllignedNumber(buf, off + 10, 0, 2)],
				link: util.getBitAllignedNumber(buf, off + 10, 2, 2),
				profile: util.getBitAllignedNumber(buf, off + 10, 4, 4),
				maxBand: util.getBitAllignedNumber(buf, off + 11, 0, 6),
				intensityStereo: util.isBitSet(buf, off + 11, 6),
				midSideStereo: util.isBitSet(buf, off + 11, 7),
				titlePeak: Token.UINT16_LE.get(buf, off + 12),
				titleGain: Token.UINT16_LE.get(buf, off + 14),
				albumPeak: Token.UINT16_LE.get(buf, off + 16),
				albumGain: Token.UINT16_LE.get(buf, off + 18),
				lastFrameLength: Token.UINT32_LE.get(buf, off + 20) >>> 20 & 2047,
				trueGapless: util.isBitSet(buf, off + 23, 0)
			};
			header.lastFrameLength = header.trueGapless ? Token.UINT32_LE.get(buf, 20) >>> 20 & 2047 : 0;
			return header;
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/musepack/sv7/MpcSv7Parser.js
var require_MpcSv7Parser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MpcSv7Parser = void 0;
	var debug_1 = require_browser$3();
	var BasicParser_1 = require_BasicParser();
	var APEv2Parser_1 = require_APEv2Parser();
	var BitReader_1 = require_BitReader();
	var SV7 = require_StreamVersion7();
	var debug = (0, debug_1.default)("music-metadata:parser:musepack");
	var MpcSv7Parser = class extends BasicParser_1.BasicParser {
		constructor() {
			super(...arguments);
			this.audioLength = 0;
		}
		async parse() {
			const header = await this.tokenizer.readToken(SV7.Header);
			if (header.signature !== "MP+") throw new Error("Unexpected magic number");
			debug(`stream-version=${header.streamMajorVersion}.${header.streamMinorVersion}`);
			this.metadata.setFormat("container", "Musepack, SV7");
			this.metadata.setFormat("sampleRate", header.sampleFrequency);
			const numberOfSamples = 1152 * (header.frameCount - 1) + header.lastFrameLength;
			this.metadata.setFormat("numberOfSamples", numberOfSamples);
			this.duration = numberOfSamples / header.sampleFrequency;
			this.metadata.setFormat("duration", this.duration);
			this.bitreader = new BitReader_1.BitReader(this.tokenizer);
			this.metadata.setFormat("numberOfChannels", header.midSideStereo || header.intensityStereo ? 2 : 1);
			const version = await this.bitreader.read(8);
			this.metadata.setFormat("codec", (version / 100).toFixed(2));
			await this.skipAudioData(header.frameCount);
			debug(`End of audio stream, switching to APEv2, offset=${this.tokenizer.position}`);
			return APEv2Parser_1.APEv2Parser.tryParseApeHeader(this.metadata, this.tokenizer, this.options);
		}
		async skipAudioData(frameCount) {
			while (frameCount-- > 0) {
				const frameLength = await this.bitreader.read(20);
				this.audioLength += 20 + frameLength;
				await this.bitreader.ignore(frameLength);
			}
			const lastFrameLength = await this.bitreader.read(11);
			this.audioLength += lastFrameLength;
			this.metadata.setFormat("bitrate", this.audioLength / this.duration);
		}
	};
	exports.MpcSv7Parser = MpcSv7Parser;
}));
//#endregion
//#region node_modules/music-metadata/lib/musepack/index.js
var require_musepack = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	var debug_1 = require_browser$3();
	var Token = require_lib$2();
	var AbstractID3Parser_1 = require_AbstractID3Parser();
	var MpcSv8Parser_1 = require_MpcSv8Parser();
	var MpcSv7Parser_1 = require_MpcSv7Parser();
	var debug = (0, debug_1.default)("music-metadata:parser:musepack");
	var MusepackParser = class extends AbstractID3Parser_1.AbstractID3Parser {
		async postId3v2Parse() {
			const signature = await this.tokenizer.peekToken(new Token.StringType(3, "binary"));
			let mpcParser;
			switch (signature) {
				case "MP+":
					debug("Musepack stream-version 7");
					mpcParser = new MpcSv7Parser_1.MpcSv7Parser();
					break;
				case "MPC":
					debug("Musepack stream-version 8");
					mpcParser = new MpcSv8Parser_1.MpcSv8Parser();
					break;
				default: throw new Error("Invalid Musepack signature prefix");
			}
			mpcParser.init(this.metadata, this.tokenizer, this.options);
			return mpcParser.parse();
		}
	};
	exports.default = MusepackParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/opus/Opus.js
var require_Opus = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.IdHeader = void 0;
	var Token = require_lib$2();
	/**
	* Opus ID Header parser
	* Ref: https://wiki.xiph.org/OggOpus#ID_Header
	*/
	var IdHeader = class {
		constructor(len) {
			this.len = len;
			if (len < 19) throw new Error("ID-header-page 0 should be at least 19 bytes long");
		}
		get(buf, off) {
			return {
				magicSignature: new Token.StringType(8, "ascii").get(buf, off + 0),
				version: buf.readUInt8(off + 8),
				channelCount: buf.readUInt8(off + 9),
				preSkip: buf.readInt16LE(off + 10),
				inputSampleRate: buf.readInt32LE(off + 12),
				outputGain: buf.readInt16LE(off + 16),
				channelMapping: buf.readUInt8(off + 18)
			};
		}
	};
	exports.IdHeader = IdHeader;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/opus/OpusParser.js
var require_OpusParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.OpusParser = void 0;
	var Token = require_lib$2();
	var VorbisParser_1 = require_VorbisParser();
	var Opus = require_Opus();
	/**
	* Opus parser
	* Internet Engineering Task Force (IETF) - RFC 6716
	* Used by OggParser
	*/
	var OpusParser = class extends VorbisParser_1.VorbisParser {
		constructor(metadata, options, tokenizer) {
			super(metadata, options);
			this.tokenizer = tokenizer;
			this.lastPos = -1;
		}
		/**
		* Parse first Opus Ogg page
		* @param {IPageHeader} header
		* @param {Buffer} pageData
		*/
		parseFirstPage(header, pageData) {
			this.metadata.setFormat("codec", "Opus");
			this.idHeader = new Opus.IdHeader(pageData.length).get(pageData, 0);
			if (this.idHeader.magicSignature !== "OpusHead") throw new Error("Illegal ogg/Opus magic-signature");
			this.metadata.setFormat("sampleRate", this.idHeader.inputSampleRate);
			this.metadata.setFormat("numberOfChannels", this.idHeader.channelCount);
		}
		parseFullPage(pageData) {
			switch (new Token.StringType(8, "ascii").get(pageData, 0)) {
				case "OpusTags":
					this.parseUserCommentList(pageData, 8);
					this.lastPos = this.tokenizer.position - pageData.length;
					break;
				default: break;
			}
		}
		calculateDuration(header) {
			if (this.metadata.format.sampleRate && header.absoluteGranulePosition >= 0) {
				const pos_48bit = header.absoluteGranulePosition - this.idHeader.preSkip;
				this.metadata.setFormat("numberOfSamples", pos_48bit);
				this.metadata.setFormat("duration", pos_48bit / 48e3);
				if (this.lastPos !== -1 && this.tokenizer.fileInfo.size && this.metadata.format.duration) {
					const dataSize = this.tokenizer.fileInfo.size - this.lastPos;
					this.metadata.setFormat("bitrate", 8 * dataSize / this.metadata.format.duration);
				}
			}
		}
	};
	exports.OpusParser = OpusParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/speex/Speex.js
var require_Speex = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.Header = void 0;
	var Token = require_lib$2();
	var util = require_Util();
	/**
	* Speex Header Packet
	* Ref: https://www.speex.org/docs/manual/speex-manual/node8.html#SECTION00830000000000000000
	*/
	exports.Header = {
		len: 80,
		get: (buf, off) => {
			return {
				speex: new Token.StringType(8, "ascii").get(buf, off + 0),
				version: util.trimRightNull(new Token.StringType(20, "ascii").get(buf, off + 8)),
				version_id: buf.readInt32LE(off + 28),
				header_size: buf.readInt32LE(off + 32),
				rate: buf.readInt32LE(off + 36),
				mode: buf.readInt32LE(off + 40),
				mode_bitstream_version: buf.readInt32LE(off + 44),
				nb_channels: buf.readInt32LE(off + 48),
				bitrate: buf.readInt32LE(off + 52),
				frame_size: buf.readInt32LE(off + 56),
				vbr: buf.readInt32LE(off + 60),
				frames_per_packet: buf.readInt32LE(off + 64),
				extra_headers: buf.readInt32LE(off + 68),
				reserved1: buf.readInt32LE(off + 72),
				reserved2: buf.readInt32LE(off + 76)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/speex/SpeexParser.js
var require_SpeexParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.SpeexParser = void 0;
	var debug_1 = require_browser$3();
	var VorbisParser_1 = require_VorbisParser();
	var Speex = require_Speex();
	var debug = (0, debug_1.default)("music-metadata:parser:ogg:speex");
	/**
	* Speex, RFC 5574
	* Ref:
	* - https://www.speex.org/docs/manual/speex-manual/
	* - https://tools.ietf.org/html/rfc5574
	*/
	var SpeexParser = class extends VorbisParser_1.VorbisParser {
		constructor(metadata, options, tokenizer) {
			super(metadata, options);
			this.tokenizer = tokenizer;
		}
		/**
		* Parse first Speex Ogg page
		* @param {IPageHeader} header
		* @param {Buffer} pageData
		*/
		parseFirstPage(header, pageData) {
			debug("First Ogg/Speex page");
			const speexHeader = Speex.Header.get(pageData, 0);
			this.metadata.setFormat("codec", `Speex ${speexHeader.version}`);
			this.metadata.setFormat("numberOfChannels", speexHeader.nb_channels);
			this.metadata.setFormat("sampleRate", speexHeader.rate);
			if (speexHeader.bitrate !== -1) this.metadata.setFormat("bitrate", speexHeader.bitrate);
		}
	};
	exports.SpeexParser = SpeexParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/theora/Theora.js
var require_Theora = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.IdentificationHeader = void 0;
	var Token = require_lib$2();
	/**
	* 6.2 Identification Header
	* Ref: https://theora.org/doc/Theora.pdf: 6.2 Identification Header Decode
	*/
	exports.IdentificationHeader = {
		len: 42,
		get: (buf, off) => {
			return {
				id: new Token.StringType(7, "ascii").get(buf, off),
				vmaj: buf.readUInt8(off + 7),
				vmin: buf.readUInt8(off + 8),
				vrev: buf.readUInt8(off + 9),
				vmbw: buf.readUInt16BE(off + 10),
				vmbh: buf.readUInt16BE(off + 17),
				nombr: Token.UINT24_BE.get(buf, off + 37),
				nqual: buf.readUInt8(off + 40)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/theora/TheoraParser.js
var require_TheoraParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.TheoraParser = void 0;
	var debug_1 = require_browser$3();
	var Theora_1 = require_Theora();
	var debug = (0, debug_1.default)("music-metadata:parser:ogg:theora");
	/**
	* Ref:
	* - https://theora.org/doc/Theora.pdf
	*/
	var TheoraParser = class {
		constructor(metadata, options, tokenizer) {
			this.metadata = metadata;
			this.tokenizer = tokenizer;
		}
		/**
		* Vorbis 1 parser
		* @param header Ogg Page Header
		* @param pageData Page data
		*/
		parsePage(header, pageData) {
			if (header.headerType.firstPage) this.parseFirstPage(header, pageData);
		}
		flush() {
			debug("flush");
		}
		calculateDuration(header) {
			debug("duration calculation not implemented");
		}
		/**
		* Parse first Theora Ogg page. the initial identification header packet
		* @param {IPageHeader} header
		* @param {Buffer} pageData
		*/
		parseFirstPage(header, pageData) {
			debug("First Ogg/Theora page");
			this.metadata.setFormat("codec", "Theora");
			const idHeader = Theora_1.IdentificationHeader.get(pageData, 0);
			this.metadata.setFormat("bitrate", idHeader.nombr);
		}
	};
	exports.TheoraParser = TheoraParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ogg/OggParser.js
var require_OggParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.OggParser = exports.SegmentTable = void 0;
	var Token = require_lib$2();
	var core_1 = require_core$2();
	var debug_1 = require_browser$3();
	var util = require_Util();
	var FourCC_1 = require_FourCC();
	var BasicParser_1 = require_BasicParser();
	var VorbisParser_1 = require_VorbisParser();
	var OpusParser_1 = require_OpusParser();
	var SpeexParser_1 = require_SpeexParser();
	var TheoraParser_1 = require_TheoraParser();
	var debug = (0, debug_1.default)("music-metadata:parser:ogg");
	var SegmentTable = class SegmentTable {
		static sum(buf, off, len) {
			let s = 0;
			for (let i = off; i < off + len; ++i) s += buf[i];
			return s;
		}
		constructor(header) {
			this.len = header.page_segments;
		}
		get(buf, off) {
			return { totalPageSize: SegmentTable.sum(buf, off, this.len) };
		}
	};
	exports.SegmentTable = SegmentTable;
	/**
	* Parser for Ogg logical bitstream framing
	*/
	var OggParser = class OggParser extends BasicParser_1.BasicParser {
		/**
		* Parse page
		* @returns {Promise<void>}
		*/
		async parse() {
			debug("pos=%s, parsePage()", this.tokenizer.position);
			try {
				let header;
				do {
					header = await this.tokenizer.readToken(OggParser.Header);
					if (header.capturePattern !== "OggS") throw new Error("Invalid Ogg capture pattern");
					this.metadata.setFormat("container", "Ogg");
					this.header = header;
					this.pageNumber = header.pageSequenceNo;
					debug("page#=%s, Ogg.id=%s", header.pageSequenceNo, header.capturePattern);
					const segmentTable = await this.tokenizer.readToken(new SegmentTable(header));
					debug("totalPageSize=%s", segmentTable.totalPageSize);
					const pageData = await this.tokenizer.readToken(new Token.Uint8ArrayType(segmentTable.totalPageSize));
					debug("firstPage=%s, lastPage=%s, continued=%s", header.headerType.firstPage, header.headerType.lastPage, header.headerType.continued);
					if (header.headerType.firstPage) {
						const id = new Token.StringType(7, "ascii").get(Buffer.from(pageData), 0);
						switch (id) {
							case "vorbis":
								debug("Set page consumer to Ogg/Vorbis");
								this.pageConsumer = new VorbisParser_1.VorbisParser(this.metadata, this.options);
								break;
							case "OpusHea":
								debug("Set page consumer to Ogg/Opus");
								this.pageConsumer = new OpusParser_1.OpusParser(this.metadata, this.options, this.tokenizer);
								break;
							case "Speex  ":
								debug("Set page consumer to Ogg/Speex");
								this.pageConsumer = new SpeexParser_1.SpeexParser(this.metadata, this.options, this.tokenizer);
								break;
							case "fishead":
							case "\0theora":
								debug("Set page consumer to Ogg/Theora");
								this.pageConsumer = new TheoraParser_1.TheoraParser(this.metadata, this.options, this.tokenizer);
								break;
							default: throw new Error("gg audio-codec not recognized (id=" + id + ")");
						}
					}
					this.pageConsumer.parsePage(header, pageData);
				} while (!header.headerType.lastPage);
			} catch (err) {
				if (err instanceof core_1.EndOfStreamError) {
					this.metadata.addWarning("Last OGG-page is not marked with last-page flag");
					debug(`End-of-stream`);
					this.metadata.addWarning("Last OGG-page is not marked with last-page flag");
					if (this.header) this.pageConsumer.calculateDuration(this.header);
				} else if (err.message.startsWith("FourCC")) {
					if (this.pageNumber > 0) {
						this.metadata.addWarning("Invalid FourCC ID, maybe last OGG-page is not marked with last-page flag");
						this.pageConsumer.flush();
					}
				} else throw err;
			}
		}
	};
	OggParser.Header = {
		len: 27,
		get: (buf, off) => {
			return {
				capturePattern: FourCC_1.FourCcToken.get(buf, off),
				version: Token.UINT8.get(buf, off + 4),
				headerType: {
					continued: util.getBit(buf, off + 5, 0),
					firstPage: util.getBit(buf, off + 5, 1),
					lastPage: util.getBit(buf, off + 5, 2)
				},
				absoluteGranulePosition: Number(Token.UINT64_LE.get(buf, off + 6)),
				streamSerialNumber: Token.UINT32_LE.get(buf, off + 14),
				pageSequenceNo: Token.UINT32_LE.get(buf, off + 18),
				pageChecksum: Token.UINT32_LE.get(buf, off + 22),
				page_segments: Token.UINT8.get(buf, off + 26)
			};
		}
	};
	exports.OggParser = OggParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/riff/RiffChunk.js
var require_RiffChunk = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ListInfoTagValue = exports.Header = void 0;
	var Token = require_lib$2();
	/**
	* Common RIFF chunk header
	*/
	exports.Header = {
		len: 8,
		get: (buf, off) => {
			return {
				chunkID: buf.toString("binary", off, off + 4),
				chunkSize: Token.UINT32_LE.get(buf, 4)
			};
		}
	};
	/**
	* Token to parse RIFF-INFO tag value
	*/
	var ListInfoTagValue = class {
		constructor(tagHeader) {
			this.tagHeader = tagHeader;
			this.len = tagHeader.chunkSize;
			this.len += this.len & 1;
		}
		get(buf, off) {
			return new Token.StringType(this.tagHeader.chunkSize, "ascii").get(buf, off);
		}
	};
	exports.ListInfoTagValue = ListInfoTagValue;
}));
//#endregion
//#region node_modules/music-metadata/lib/wav/WaveChunk.js
var require_WaveChunk = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.FactChunk = exports.Format = exports.WaveFormat = void 0;
	(function(WaveFormat) {
		WaveFormat[WaveFormat["PCM"] = 1] = "PCM";
		WaveFormat[WaveFormat["ADPCM"] = 2] = "ADPCM";
		WaveFormat[WaveFormat["IEEE_FLOAT"] = 3] = "IEEE_FLOAT";
		WaveFormat[WaveFormat["MPEG_ADTS_AAC"] = 5632] = "MPEG_ADTS_AAC";
		WaveFormat[WaveFormat["MPEG_LOAS"] = 5634] = "MPEG_LOAS";
		WaveFormat[WaveFormat["RAW_AAC1"] = 255] = "RAW_AAC1";
		WaveFormat[WaveFormat["DOLBY_AC3_SPDIF"] = 146] = "DOLBY_AC3_SPDIF";
		WaveFormat[WaveFormat["DVM"] = 8192] = "DVM";
		WaveFormat[WaveFormat["RAW_SPORT"] = 576] = "RAW_SPORT";
		WaveFormat[WaveFormat["ESST_AC3"] = 577] = "ESST_AC3";
		WaveFormat[WaveFormat["DRM"] = 9] = "DRM";
		WaveFormat[WaveFormat["DTS2"] = 8193] = "DTS2";
		WaveFormat[WaveFormat["MPEG"] = 80] = "MPEG";
	})(exports.WaveFormat || (exports.WaveFormat = {}));
	/**
	* format chunk; chunk-id is "fmt "
	* http://soundfile.sapp.org/doc/WaveFormat/
	*/
	var Format = class {
		constructor(header) {
			if (header.chunkSize < 16) throw new Error("Invalid chunk size");
			this.len = header.chunkSize;
		}
		get(buf, off) {
			return {
				wFormatTag: buf.readUInt16LE(off),
				nChannels: buf.readUInt16LE(off + 2),
				nSamplesPerSec: buf.readUInt32LE(off + 4),
				nAvgBytesPerSec: buf.readUInt32LE(off + 8),
				nBlockAlign: buf.readUInt16LE(off + 12),
				wBitsPerSample: buf.readUInt16LE(off + 14)
			};
		}
	};
	exports.Format = Format;
	/**
	* Fact chunk; chunk-id is "fact"
	* http://www-mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html
	* http://www.recordingblogs.com/wiki/fact-chunk-of-a-wave-file
	*/
	var FactChunk = class {
		constructor(header) {
			if (header.chunkSize < 4) throw new Error("Invalid fact chunk size.");
			this.len = header.chunkSize;
		}
		get(buf, off) {
			return { dwSampleLength: buf.readUInt32LE(off) };
		}
	};
	exports.FactChunk = FactChunk;
}));
//#endregion
//#region node_modules/music-metadata/lib/wav/BwfChunk.js
var require_BwfChunk = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.BroadcastAudioExtensionChunk = void 0;
	var Token = require_lib$2();
	var Util_1 = require_Util();
	/**
	* Broadcast Audio Extension Chunk
	* Ref: https://tech.ebu.ch/docs/tech/tech3285.pdf
	*/
	exports.BroadcastAudioExtensionChunk = {
		len: 420,
		get: (uint8array, off) => {
			return {
				description: (0, Util_1.stripNulls)(new Token.StringType(256, "ascii").get(uint8array, off)).trim(),
				originator: (0, Util_1.stripNulls)(new Token.StringType(32, "ascii").get(uint8array, off + 256)).trim(),
				originatorReference: (0, Util_1.stripNulls)(new Token.StringType(32, "ascii").get(uint8array, off + 288)).trim(),
				originationDate: (0, Util_1.stripNulls)(new Token.StringType(10, "ascii").get(uint8array, off + 320)).trim(),
				originationTime: (0, Util_1.stripNulls)(new Token.StringType(8, "ascii").get(uint8array, off + 330)).trim(),
				timeReferenceLow: Token.UINT32_LE.get(uint8array, off + 338),
				timeReferenceHigh: Token.UINT32_LE.get(uint8array, off + 342),
				version: Token.UINT16_LE.get(uint8array, off + 346),
				umid: new Token.Uint8ArrayType(64).get(uint8array, off + 348),
				loudnessValue: Token.UINT16_LE.get(uint8array, off + 412),
				maxTruePeakLevel: Token.UINT16_LE.get(uint8array, off + 414),
				maxMomentaryLoudness: Token.UINT16_LE.get(uint8array, off + 416),
				maxShortTermLoudness: Token.UINT16_LE.get(uint8array, off + 418)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/wav/WaveParser.js
var require_WaveParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.WaveParser = void 0;
	var strtok3 = require_core$2();
	var Token = require_lib$2();
	var debug_1 = require_browser$3();
	var riff = require_RiffChunk();
	var WaveChunk = require_WaveChunk();
	var ID3v2Parser_1 = require_ID3v2Parser();
	var util = require_Util();
	var FourCC_1 = require_FourCC();
	var BasicParser_1 = require_BasicParser();
	var BwfChunk_1 = require_BwfChunk();
	var debug = (0, debug_1.default)("music-metadata:parser:RIFF");
	/**
	* Resource Interchange File Format (RIFF) Parser
	*
	* WAVE PCM soundfile format
	*
	* Ref:
	* - http://www.johnloomis.org/cpe102/asgn/asgn1/riff.html
	* - http://soundfile.sapp.org/doc/WaveFormat
	*
	* ToDo: Split WAVE part from RIFF parser
	*/
	var WaveParser = class extends BasicParser_1.BasicParser {
		async parse() {
			const riffHeader = await this.tokenizer.readToken(riff.Header);
			debug(`pos=${this.tokenizer.position}, parse: chunkID=${riffHeader.chunkID}`);
			if (riffHeader.chunkID !== "RIFF") return;
			return this.parseRiffChunk(riffHeader.chunkSize).catch((err) => {
				if (!(err instanceof strtok3.EndOfStreamError)) throw err;
			});
		}
		async parseRiffChunk(chunkSize) {
			const type = await this.tokenizer.readToken(FourCC_1.FourCcToken);
			this.metadata.setFormat("container", type);
			switch (type) {
				case "WAVE": return this.readWaveChunk(chunkSize - FourCC_1.FourCcToken.len);
				default: throw new Error(`Unsupported RIFF format: RIFF/${type}`);
			}
		}
		async readWaveChunk(remaining) {
			while (remaining >= riff.Header.len) {
				const header = await this.tokenizer.readToken(riff.Header);
				remaining -= riff.Header.len + header.chunkSize;
				if (header.chunkSize > remaining) this.metadata.addWarning("Data chunk size exceeds file size");
				this.header = header;
				debug(`pos=${this.tokenizer.position}, readChunk: chunkID=RIFF/WAVE/${header.chunkID}`);
				switch (header.chunkID) {
					case "LIST":
						await this.parseListTag(header);
						break;
					case "fact":
						this.metadata.setFormat("lossless", false);
						this.fact = await this.tokenizer.readToken(new WaveChunk.FactChunk(header));
						break;
					case "fmt ":
						const fmt = await this.tokenizer.readToken(new WaveChunk.Format(header));
						let subFormat = WaveChunk.WaveFormat[fmt.wFormatTag];
						if (!subFormat) {
							debug("WAVE/non-PCM format=" + fmt.wFormatTag);
							subFormat = "non-PCM (" + fmt.wFormatTag + ")";
						}
						this.metadata.setFormat("codec", subFormat);
						this.metadata.setFormat("bitsPerSample", fmt.wBitsPerSample);
						this.metadata.setFormat("sampleRate", fmt.nSamplesPerSec);
						this.metadata.setFormat("numberOfChannels", fmt.nChannels);
						this.metadata.setFormat("bitrate", fmt.nBlockAlign * fmt.nSamplesPerSec * 8);
						this.blockAlign = fmt.nBlockAlign;
						break;
					case "id3 ":
					case "ID3 ":
						const id3_data = await this.tokenizer.readToken(new Token.Uint8ArrayType(header.chunkSize));
						const rst = strtok3.fromBuffer(id3_data);
						await new ID3v2Parser_1.ID3v2Parser().parse(this.metadata, rst, this.options);
						break;
					case "data":
						if (this.metadata.format.lossless !== false) this.metadata.setFormat("lossless", true);
						let chunkSize = header.chunkSize;
						if (this.tokenizer.fileInfo.size) {
							const calcRemaining = this.tokenizer.fileInfo.size - this.tokenizer.position;
							if (calcRemaining < chunkSize) {
								this.metadata.addWarning("data chunk length exceeding file length");
								chunkSize = calcRemaining;
							}
						}
						const numberOfSamples = this.fact ? this.fact.dwSampleLength : chunkSize === 4294967295 ? void 0 : chunkSize / this.blockAlign;
						if (numberOfSamples) {
							this.metadata.setFormat("numberOfSamples", numberOfSamples);
							this.metadata.setFormat("duration", numberOfSamples / this.metadata.format.sampleRate);
						}
						if (this.metadata.format.codec === "ADPCM") this.metadata.setFormat("bitrate", 352e3);
						else this.metadata.setFormat("bitrate", this.blockAlign * this.metadata.format.sampleRate * 8);
						await this.tokenizer.ignore(header.chunkSize);
						break;
					case "bext":
						const bext = await this.tokenizer.readToken(BwfChunk_1.BroadcastAudioExtensionChunk);
						Object.keys(bext).forEach((key) => {
							this.metadata.addTag("exif", "bext." + key, bext[key]);
						});
						const bextRemaining = header.chunkSize - BwfChunk_1.BroadcastAudioExtensionChunk.len;
						await this.tokenizer.ignore(bextRemaining);
						break;
					case "\0\0\0\0":
						debug(`Ignore padding chunk: RIFF/${header.chunkID} of ${header.chunkSize} bytes`);
						this.metadata.addWarning("Ignore chunk: RIFF/" + header.chunkID);
						await this.tokenizer.ignore(header.chunkSize);
						break;
					default:
						debug(`Ignore chunk: RIFF/${header.chunkID} of ${header.chunkSize} bytes`);
						this.metadata.addWarning("Ignore chunk: RIFF/" + header.chunkID);
						await this.tokenizer.ignore(header.chunkSize);
				}
				if (this.header.chunkSize % 2 === 1) {
					debug("Read odd padding byte");
					await this.tokenizer.ignore(1);
				}
			}
		}
		async parseListTag(listHeader) {
			const listType = await this.tokenizer.readToken(new Token.StringType(4, "binary"));
			debug("pos=%s, parseListTag: chunkID=RIFF/WAVE/LIST/%s", this.tokenizer.position, listType);
			switch (listType) {
				case "INFO": return this.parseRiffInfoTags(listHeader.chunkSize - 4);
				default:
					this.metadata.addWarning("Ignore chunk: RIFF/WAVE/LIST/" + listType);
					debug("Ignoring chunkID=RIFF/WAVE/LIST/" + listType);
					return this.tokenizer.ignore(listHeader.chunkSize - 4).then();
			}
		}
		async parseRiffInfoTags(chunkSize) {
			while (chunkSize >= 8) {
				const header = await this.tokenizer.readToken(riff.Header);
				const valueToken = new riff.ListInfoTagValue(header);
				const value = await this.tokenizer.readToken(valueToken);
				this.addTag(header.chunkID, util.stripNulls(value));
				chunkSize -= 8 + valueToken.len;
			}
			if (chunkSize !== 0) throw Error("Illegal remaining size: " + chunkSize);
		}
		addTag(id, value) {
			this.metadata.addTag("exif", id, value);
		}
	};
	exports.WaveParser = WaveParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/wavpack/WavPackToken.js
var require_WavPackToken = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.WavPack = void 0;
	var Token = require_lib$2();
	var FourCC_1 = require_FourCC();
	var SampleRates = [
		6e3,
		8e3,
		9600,
		11025,
		12e3,
		16e3,
		22050,
		24e3,
		32e3,
		44100,
		48e3,
		64e3,
		88200,
		96e3,
		192e3,
		-1
	];
	var WavPack = class WavPack {
		static isBitSet(flags, bitOffset) {
			return WavPack.getBitAllignedNumber(flags, bitOffset, 1) === 1;
		}
		static getBitAllignedNumber(flags, bitOffset, len) {
			return flags >>> bitOffset & 4294967295 >>> 32 - len;
		}
	};
	/**
	* WavPack Block Header
	*
	* 32-byte little-endian header at the front of every WavPack block
	*
	* Ref: http://www.wavpack.com/WavPack5FileFormat.pdf (page 2/6: 2.0 "Block Header")
	*/
	WavPack.BlockHeaderToken = {
		len: 32,
		get: (buf, off) => {
			const flags = Token.UINT32_LE.get(buf, off + 24);
			const res = {
				BlockID: FourCC_1.FourCcToken.get(buf, off),
				blockSize: Token.UINT32_LE.get(buf, off + 4),
				version: Token.UINT16_LE.get(buf, off + 8),
				totalSamples: Token.UINT32_LE.get(buf, off + 12),
				blockIndex: Token.UINT32_LE.get(buf, off + 16),
				blockSamples: Token.UINT32_LE.get(buf, off + 20),
				flags: {
					bitsPerSample: (1 + WavPack.getBitAllignedNumber(flags, 0, 2)) * 8,
					isMono: WavPack.isBitSet(flags, 2),
					isHybrid: WavPack.isBitSet(flags, 3),
					isJointStereo: WavPack.isBitSet(flags, 4),
					crossChannel: WavPack.isBitSet(flags, 5),
					hybridNoiseShaping: WavPack.isBitSet(flags, 6),
					floatingPoint: WavPack.isBitSet(flags, 7),
					samplingRate: SampleRates[WavPack.getBitAllignedNumber(flags, 23, 4)],
					isDSD: WavPack.isBitSet(flags, 31)
				},
				crc: new Token.Uint8ArrayType(4).get(buf, off + 28)
			};
			if (res.flags.isDSD) res.totalSamples *= 8;
			return res;
		}
	};
	/**
	* 3.0 Metadata Sub-Blocks
	* Ref: http://www.wavpack.com/WavPack5FileFormat.pdf (page 4/6: 3.0 "Metadata Sub-Block")
	*/
	WavPack.MetadataIdToken = {
		len: 1,
		get: (buf, off) => {
			return {
				functionId: WavPack.getBitAllignedNumber(buf[off], 0, 6),
				isOptional: WavPack.isBitSet(buf[off], 5),
				isOddSize: WavPack.isBitSet(buf[off], 6),
				largeBlock: WavPack.isBitSet(buf[off], 7)
			};
		}
	};
	exports.WavPack = WavPack;
}));
//#endregion
//#region node_modules/music-metadata/lib/wavpack/WavPackParser.js
var require_WavPackParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.WavPackParser = void 0;
	var Token = require_lib$2();
	var APEv2Parser_1 = require_APEv2Parser();
	var FourCC_1 = require_FourCC();
	var BasicParser_1 = require_BasicParser();
	var WavPackToken_1 = require_WavPackToken();
	var debug = (0, require_browser$3().default)("music-metadata:parser:WavPack");
	/**
	* WavPack Parser
	*/
	var WavPackParser = class extends BasicParser_1.BasicParser {
		async parse() {
			this.audioDataSize = 0;
			await this.parseWavPackBlocks();
			return APEv2Parser_1.APEv2Parser.tryParseApeHeader(this.metadata, this.tokenizer, this.options);
		}
		async parseWavPackBlocks() {
			do {
				if (await this.tokenizer.peekToken(FourCC_1.FourCcToken) !== "wvpk") break;
				const header = await this.tokenizer.readToken(WavPackToken_1.WavPack.BlockHeaderToken);
				if (header.BlockID !== "wvpk") throw new Error("Invalid WavPack Block-ID");
				debug(`WavPack header blockIndex=${header.blockIndex}, len=${WavPackToken_1.WavPack.BlockHeaderToken.len}`);
				if (header.blockIndex === 0 && !this.metadata.format.container) {
					this.metadata.setFormat("container", "WavPack");
					this.metadata.setFormat("lossless", !header.flags.isHybrid);
					this.metadata.setFormat("bitsPerSample", header.flags.bitsPerSample);
					if (!header.flags.isDSD) {
						this.metadata.setFormat("sampleRate", header.flags.samplingRate);
						this.metadata.setFormat("duration", header.totalSamples / header.flags.samplingRate);
					}
					this.metadata.setFormat("numberOfChannels", header.flags.isMono ? 1 : 2);
					this.metadata.setFormat("numberOfSamples", header.totalSamples);
					this.metadata.setFormat("codec", header.flags.isDSD ? "DSD" : "PCM");
				}
				const ignoreBytes = header.blockSize - (WavPackToken_1.WavPack.BlockHeaderToken.len - 8);
				await (header.blockIndex === 0 ? this.parseMetadataSubBlock(header, ignoreBytes) : this.tokenizer.ignore(ignoreBytes));
				if (header.blockSamples > 0) this.audioDataSize += header.blockSize;
			} while (!this.tokenizer.fileInfo.size || this.tokenizer.fileInfo.size - this.tokenizer.position >= WavPackToken_1.WavPack.BlockHeaderToken.len);
			this.metadata.setFormat("bitrate", this.audioDataSize * 8 / this.metadata.format.duration);
		}
		/**
		* Ref: http://www.wavpack.com/WavPack5FileFormat.pdf, 3.0 Metadata Sub-blocks
		* @param remainingLength
		*/
		async parseMetadataSubBlock(header, remainingLength) {
			while (remainingLength > WavPackToken_1.WavPack.MetadataIdToken.len) {
				const id = await this.tokenizer.readToken(WavPackToken_1.WavPack.MetadataIdToken);
				const dataSizeInWords = await this.tokenizer.readNumber(id.largeBlock ? Token.UINT24_LE : Token.UINT8);
				const data = Buffer.alloc(dataSizeInWords * 2 - (id.isOddSize ? 1 : 0));
				await this.tokenizer.readBuffer(data);
				debug(`Metadata Sub-Blocks functionId=0x${id.functionId.toString(16)}, id.largeBlock=${id.largeBlock},data-size=${data.length}`);
				switch (id.functionId) {
					case 0: break;
					case 14:
						debug("ID_DSD_BLOCK");
						const mp = 1 << data.readUInt8(0);
						const samplingRate = header.flags.samplingRate * mp * 8;
						if (!header.flags.isDSD) throw new Error("Only expect DSD block if DSD-flag is set");
						this.metadata.setFormat("sampleRate", samplingRate);
						this.metadata.setFormat("duration", header.totalSamples / samplingRate);
						break;
					case 36:
						debug("ID_ALT_TRAILER: trailer for non-wav files");
						break;
					case 38:
						this.metadata.setFormat("audioMD5", data);
						break;
					case 47:
						debug(`ID_BLOCK_CHECKSUM: checksum=${data.toString("hex")}`);
						break;
					default:
						debug(`Ignore unsupported meta-sub-block-id functionId=0x${id.functionId.toString(16)}`);
						break;
				}
				remainingLength -= WavPackToken_1.WavPack.MetadataIdToken.len + (id.largeBlock ? Token.UINT24_LE.len : Token.UINT8.len) + dataSizeInWords * 2;
				debug(`remainingLength=${remainingLength}`);
				if (id.isOddSize) this.tokenizer.ignore(1);
			}
			if (remainingLength !== 0) throw new Error("metadata-sub-block should fit it remaining length");
		}
	};
	exports.WavPackParser = WavPackParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/dsf/DsfChunk.js
var require_DsfChunk = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.FormatChunk = exports.ChannelType = exports.DsdChunk = exports.ChunkHeader = void 0;
	var Token = require_lib$2();
	var FourCC_1 = require_FourCC();
	/**
	* Common chunk DSD header: the 'chunk name (Four-CC)' & chunk size
	*/
	exports.ChunkHeader = {
		len: 12,
		get: (buf, off) => {
			return {
				id: FourCC_1.FourCcToken.get(buf, off),
				size: Token.UINT64_LE.get(buf, off + 4)
			};
		}
	};
	/**
	* Common chunk DSD header: the 'chunk name (Four-CC)' & chunk size
	*/
	exports.DsdChunk = {
		len: 16,
		get: (buf, off) => {
			return {
				fileSize: Token.INT64_LE.get(buf, off),
				metadataPointer: Token.INT64_LE.get(buf, off + 8)
			};
		}
	};
	(function(ChannelType) {
		ChannelType[ChannelType["mono"] = 1] = "mono";
		ChannelType[ChannelType["stereo"] = 2] = "stereo";
		ChannelType[ChannelType["channels"] = 3] = "channels";
		ChannelType[ChannelType["quad"] = 4] = "quad";
		ChannelType[ChannelType["4 channels"] = 5] = "4 channels";
		ChannelType[ChannelType["5 channels"] = 6] = "5 channels";
		ChannelType[ChannelType["5.1 channels"] = 7] = "5.1 channels";
	})(exports.ChannelType || (exports.ChannelType = {}));
	/**
	* Common chunk DSD header: the 'chunk name (Four-CC)' & chunk size
	*/
	exports.FormatChunk = {
		len: 40,
		get: (buf, off) => {
			return {
				formatVersion: Token.INT32_LE.get(buf, off),
				formatID: Token.INT32_LE.get(buf, off + 4),
				channelType: Token.INT32_LE.get(buf, off + 8),
				channelNum: Token.INT32_LE.get(buf, off + 12),
				samplingFrequency: Token.INT32_LE.get(buf, off + 16),
				bitsPerSample: Token.INT32_LE.get(buf, off + 20),
				sampleCount: Token.INT64_LE.get(buf, off + 24),
				blockSizePerChannel: Token.INT32_LE.get(buf, off + 32)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/dsf/DsfParser.js
var require_DsfParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.DsfParser = void 0;
	var debug_1 = require_browser$3();
	var AbstractID3Parser_1 = require_AbstractID3Parser();
	var DsfChunk_1 = require_DsfChunk();
	var ID3v2Parser_1 = require_ID3v2Parser();
	var debug = (0, debug_1.default)("music-metadata:parser:DSF");
	/**
	* DSF (dsd stream file) File Parser
	* Ref: https://dsd-guide.com/sites/default/files/white-papers/DSFFileFormatSpec_E.pdf
	*/
	var DsfParser = class extends AbstractID3Parser_1.AbstractID3Parser {
		async postId3v2Parse() {
			const p0 = this.tokenizer.position;
			const chunkHeader = await this.tokenizer.readToken(DsfChunk_1.ChunkHeader);
			if (chunkHeader.id !== "DSD ") throw new Error("Invalid chunk signature");
			this.metadata.setFormat("container", "DSF");
			this.metadata.setFormat("lossless", true);
			const dsdChunk = await this.tokenizer.readToken(DsfChunk_1.DsdChunk);
			if (dsdChunk.metadataPointer === BigInt(0)) debug(`No ID3v2 tag present`);
			else {
				debug(`expect ID3v2 at offset=${dsdChunk.metadataPointer}`);
				await this.parseChunks(dsdChunk.fileSize - chunkHeader.size);
				await this.tokenizer.ignore(Number(dsdChunk.metadataPointer) - this.tokenizer.position - p0);
				return new ID3v2Parser_1.ID3v2Parser().parse(this.metadata, this.tokenizer, this.options);
			}
		}
		async parseChunks(bytesRemaining) {
			while (bytesRemaining >= DsfChunk_1.ChunkHeader.len) {
				const chunkHeader = await this.tokenizer.readToken(DsfChunk_1.ChunkHeader);
				debug(`Parsing chunk name=${chunkHeader.id} size=${chunkHeader.size}`);
				switch (chunkHeader.id) {
					case "fmt ":
						const formatChunk = await this.tokenizer.readToken(DsfChunk_1.FormatChunk);
						this.metadata.setFormat("numberOfChannels", formatChunk.channelNum);
						this.metadata.setFormat("sampleRate", formatChunk.samplingFrequency);
						this.metadata.setFormat("bitsPerSample", formatChunk.bitsPerSample);
						this.metadata.setFormat("numberOfSamples", formatChunk.sampleCount);
						this.metadata.setFormat("duration", Number(formatChunk.sampleCount) / formatChunk.samplingFrequency);
						const bitrate = formatChunk.bitsPerSample * formatChunk.samplingFrequency * formatChunk.channelNum;
						this.metadata.setFormat("bitrate", bitrate);
						return;
					default:
						this.tokenizer.ignore(Number(chunkHeader.size) - DsfChunk_1.ChunkHeader.len);
						break;
				}
				bytesRemaining -= chunkHeader.size;
			}
		}
	};
	exports.DsfParser = DsfParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/dsdiff/DsdiffToken.js
var require_DsdiffToken = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ChunkHeader64 = void 0;
	var Token = require_lib$2();
	var FourCC_1 = require_FourCC();
	/**
	* DSDIFF chunk header
	* The data-size encoding is deviating from EA-IFF 85
	* Ref: http://www.sonicstudio.com/pdf/dsd/DSDIFF_1.5_Spec.pdf
	*/
	exports.ChunkHeader64 = {
		len: 12,
		get: (buf, off) => {
			return {
				chunkID: FourCC_1.FourCcToken.get(buf, off),
				chunkSize: Token.INT64_BE.get(buf, off + 4)
			};
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/dsdiff/DsdiffParser.js
var require_DsdiffParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.DsdiffParser = void 0;
	var Token = require_lib$2();
	var debug_1 = require_browser$3();
	var strtok3 = require_core$2();
	var FourCC_1 = require_FourCC();
	var BasicParser_1 = require_BasicParser();
	var ID3v2Parser_1 = require_ID3v2Parser();
	var DsdiffToken_1 = require_DsdiffToken();
	var debug = (0, debug_1.default)("music-metadata:parser:aiff");
	/**
	* DSDIFF - Direct Stream Digital Interchange File Format (Phillips)
	*
	* Ref:
	* - http://www.sonicstudio.com/pdf/dsd/DSDIFF_1.5_Spec.pdf
	*/
	var DsdiffParser = class extends BasicParser_1.BasicParser {
		async parse() {
			const header = await this.tokenizer.readToken(DsdiffToken_1.ChunkHeader64);
			if (header.chunkID !== "FRM8") throw new Error("Unexpected chunk-ID");
			const type = (await this.tokenizer.readToken(FourCC_1.FourCcToken)).trim();
			switch (type) {
				case "DSD":
					this.metadata.setFormat("container", `DSDIFF/${type}`);
					this.metadata.setFormat("lossless", true);
					return this.readFmt8Chunks(header.chunkSize - BigInt(FourCC_1.FourCcToken.len));
				default: throw Error(`Unsupported DSDIFF type: ${type}`);
			}
		}
		async readFmt8Chunks(remainingSize) {
			while (remainingSize >= DsdiffToken_1.ChunkHeader64.len) {
				const chunkHeader = await this.tokenizer.readToken(DsdiffToken_1.ChunkHeader64);
				debug(`Chunk id=${chunkHeader.chunkID}`);
				await this.readData(chunkHeader);
				remainingSize -= BigInt(DsdiffToken_1.ChunkHeader64.len) + chunkHeader.chunkSize;
			}
		}
		async readData(header) {
			debug(`Reading data of chunk[ID=${header.chunkID}, size=${header.chunkSize}]`);
			const p0 = this.tokenizer.position;
			switch (header.chunkID.trim()) {
				case "FVER":
					debug(`DSDIFF version=${await this.tokenizer.readToken(Token.UINT32_LE)}`);
					break;
				case "PROP":
					if (await this.tokenizer.readToken(FourCC_1.FourCcToken) !== "SND ") throw new Error("Unexpected PROP-chunk ID");
					await this.handleSoundPropertyChunks(header.chunkSize - BigInt(FourCC_1.FourCcToken.len));
					break;
				case "ID3":
					const id3_data = await this.tokenizer.readToken(new Token.Uint8ArrayType(Number(header.chunkSize)));
					const rst = strtok3.fromBuffer(id3_data);
					await new ID3v2Parser_1.ID3v2Parser().parse(this.metadata, rst, this.options);
					break;
				default:
					debug(`Ignore chunk[ID=${header.chunkID}, size=${header.chunkSize}]`);
					break;
				case "DSD":
					this.metadata.setFormat("numberOfSamples", Number(header.chunkSize * BigInt(8) / BigInt(this.metadata.format.numberOfChannels)));
					this.metadata.setFormat("duration", this.metadata.format.numberOfSamples / this.metadata.format.sampleRate);
					break;
			}
			const remaining = header.chunkSize - BigInt(this.tokenizer.position - p0);
			if (remaining > 0) {
				debug(`After Parsing chunk, remaining ${remaining} bytes`);
				await this.tokenizer.ignore(Number(remaining));
			}
		}
		async handleSoundPropertyChunks(remainingSize) {
			debug(`Parsing sound-property-chunks, remainingSize=${remainingSize}`);
			while (remainingSize > 0) {
				const sndPropHeader = await this.tokenizer.readToken(DsdiffToken_1.ChunkHeader64);
				debug(`Sound-property-chunk[ID=${sndPropHeader.chunkID}, size=${sndPropHeader.chunkSize}]`);
				const p0 = this.tokenizer.position;
				switch (sndPropHeader.chunkID.trim()) {
					case "FS":
						const sampleRate = await this.tokenizer.readToken(Token.UINT32_BE);
						this.metadata.setFormat("sampleRate", sampleRate);
						break;
					case "CHNL":
						const numChannels = await this.tokenizer.readToken(Token.UINT16_BE);
						this.metadata.setFormat("numberOfChannels", numChannels);
						await this.handleChannelChunks(sndPropHeader.chunkSize - BigInt(Token.UINT16_BE.len));
						break;
					case "CMPR":
						const compressionIdCode = (await this.tokenizer.readToken(FourCC_1.FourCcToken)).trim();
						const count = await this.tokenizer.readToken(Token.UINT8);
						const compressionName = await this.tokenizer.readToken(new Token.StringType(count, "ascii"));
						if (compressionIdCode === "DSD") {
							this.metadata.setFormat("lossless", true);
							this.metadata.setFormat("bitsPerSample", 1);
						}
						this.metadata.setFormat("codec", `${compressionIdCode} (${compressionName})`);
						break;
					case "ABSS":
						debug(`ABSS ${await this.tokenizer.readToken(Token.UINT16_BE)}:${await this.tokenizer.readToken(Token.UINT8)}:${await this.tokenizer.readToken(Token.UINT8)}.${await this.tokenizer.readToken(Token.UINT32_BE)}`);
						break;
					case "LSCO":
						debug(`LSCO lsConfig=${await this.tokenizer.readToken(Token.UINT16_BE)}`);
						break;
					default:
						debug(`Unknown sound-property-chunk[ID=${sndPropHeader.chunkID}, size=${sndPropHeader.chunkSize}]`);
						await this.tokenizer.ignore(Number(sndPropHeader.chunkSize));
				}
				const remaining = sndPropHeader.chunkSize - BigInt(this.tokenizer.position - p0);
				if (remaining > 0) {
					debug(`After Parsing sound-property-chunk ${sndPropHeader.chunkSize}, remaining ${remaining} bytes`);
					await this.tokenizer.ignore(Number(remaining));
				}
				remainingSize -= BigInt(DsdiffToken_1.ChunkHeader64.len) + sndPropHeader.chunkSize;
				debug(`Parsing sound-property-chunks, remainingSize=${remainingSize}`);
			}
			if (this.metadata.format.lossless && this.metadata.format.sampleRate && this.metadata.format.numberOfChannels && this.metadata.format.bitsPerSample) {
				const bitrate = this.metadata.format.sampleRate * this.metadata.format.numberOfChannels * this.metadata.format.bitsPerSample;
				this.metadata.setFormat("bitrate", bitrate);
			}
		}
		async handleChannelChunks(remainingSize) {
			debug(`Parsing channel-chunks, remainingSize=${remainingSize}`);
			const channels = [];
			while (remainingSize >= FourCC_1.FourCcToken.len) {
				const channelId = await this.tokenizer.readToken(FourCC_1.FourCcToken);
				debug(`Channel[ID=${channelId}]`);
				channels.push(channelId);
				remainingSize -= BigInt(FourCC_1.FourCcToken.len);
			}
			debug(`Channels: ${channels.join(", ")}`);
			return channels;
		}
	};
	exports.DsdiffParser = DsdiffParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/matroska/MatroskaDtd.js
var require_MatroskaDtd = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.elements = void 0;
	var types_1 = require_types();
	/**
	* Elements of document type description
	* Derived from https://github.com/tungol/EBML/blob/master/doctypes/matroska.dtd
	* Extended with:
	* - https://www.matroska.org/technical/specs/index.html
	*/
	exports.elements = {
		440786851: {
			name: "ebml",
			container: {
				17030: {
					name: "ebmlVersion",
					value: types_1.DataType.uint
				},
				17143: {
					name: "ebmlReadVersion",
					value: types_1.DataType.uint
				},
				17138: {
					name: "ebmlMaxIDWidth",
					value: types_1.DataType.uint
				},
				17139: {
					name: "ebmlMaxSizeWidth",
					value: types_1.DataType.uint
				},
				17026: {
					name: "docType",
					value: types_1.DataType.string
				},
				17031: {
					name: "docTypeVersion",
					value: types_1.DataType.uint
				},
				17029: {
					name: "docTypeReadVersion",
					value: types_1.DataType.uint
				}
			}
		},
		408125543: {
			name: "segment",
			container: {
				290298740: {
					name: "seekHead",
					container: { 19899: {
						name: "seek",
						container: {
							21419: {
								name: "seekId",
								value: types_1.DataType.binary
							},
							21420: {
								name: "seekPosition",
								value: types_1.DataType.uint
							}
						}
					} }
				},
				357149030: {
					name: "info",
					container: {
						29604: {
							name: "uid",
							value: types_1.DataType.uid
						},
						29572: {
							name: "filename",
							value: types_1.DataType.string
						},
						3979555: {
							name: "prevUID",
							value: types_1.DataType.uid
						},
						3965867: {
							name: "prevFilename",
							value: types_1.DataType.string
						},
						4110627: {
							name: "nextUID",
							value: types_1.DataType.uid
						},
						4096955: {
							name: "nextFilename",
							value: types_1.DataType.string
						},
						2807729: {
							name: "timecodeScale",
							value: types_1.DataType.uint
						},
						17545: {
							name: "duration",
							value: types_1.DataType.float
						},
						17505: {
							name: "dateUTC",
							value: types_1.DataType.uint
						},
						31657: {
							name: "title",
							value: types_1.DataType.string
						},
						19840: {
							name: "muxingApp",
							value: types_1.DataType.string
						},
						22337: {
							name: "writingApp",
							value: types_1.DataType.string
						}
					}
				},
				524531317: {
					name: "cluster",
					multiple: true,
					container: {
						231: {
							name: "timecode",
							value: types_1.DataType.uid
						},
						163: {
							name: "unknown",
							value: types_1.DataType.binary
						},
						167: {
							name: "position",
							value: types_1.DataType.uid
						},
						171: {
							name: "prevSize",
							value: types_1.DataType.uid
						}
					}
				},
				374648427: {
					name: "tracks",
					container: { 174: {
						name: "entries",
						multiple: true,
						container: {
							215: {
								name: "trackNumber",
								value: types_1.DataType.uint
							},
							29637: {
								name: "uid",
								value: types_1.DataType.uid
							},
							131: {
								name: "trackType",
								value: types_1.DataType.uint
							},
							185: {
								name: "flagEnabled",
								value: types_1.DataType.bool
							},
							136: {
								name: "flagDefault",
								value: types_1.DataType.bool
							},
							21930: {
								name: "flagForced",
								value: types_1.DataType.bool
							},
							156: {
								name: "flagLacing",
								value: types_1.DataType.bool
							},
							28135: {
								name: "minCache",
								value: types_1.DataType.uint
							},
							28136: {
								name: "maxCache",
								value: types_1.DataType.uint
							},
							2352003: {
								name: "defaultDuration",
								value: types_1.DataType.uint
							},
							2306383: {
								name: "timecodeScale",
								value: types_1.DataType.float
							},
							21358: {
								name: "name",
								value: types_1.DataType.string
							},
							2274716: {
								name: "language",
								value: types_1.DataType.string
							},
							134: {
								name: "codecID",
								value: types_1.DataType.string
							},
							25506: {
								name: "codecPrivate",
								value: types_1.DataType.binary
							},
							2459272: {
								name: "codecName",
								value: types_1.DataType.string
							},
							3839639: {
								name: "codecSettings",
								value: types_1.DataType.string
							},
							3883072: {
								name: "codecInfoUrl",
								value: types_1.DataType.string
							},
							2536e3: {
								name: "codecDownloadUrl",
								value: types_1.DataType.string
							},
							170: {
								name: "codecDecodeAll",
								value: types_1.DataType.bool
							},
							28587: {
								name: "trackOverlay",
								value: types_1.DataType.uint
							},
							224: {
								name: "video",
								container: {
									154: {
										name: "flagInterlaced",
										value: types_1.DataType.bool
									},
									21432: {
										name: "stereoMode",
										value: types_1.DataType.uint
									},
									176: {
										name: "pixelWidth",
										value: types_1.DataType.uint
									},
									186: {
										name: "pixelHeight",
										value: types_1.DataType.uint
									},
									21680: {
										name: "displayWidth",
										value: types_1.DataType.uint
									},
									21690: {
										name: "displayHeight",
										value: types_1.DataType.uint
									},
									21683: {
										name: "aspectRatioType",
										value: types_1.DataType.uint
									},
									3061028: {
										name: "colourSpace",
										value: types_1.DataType.uint
									},
									3126563: {
										name: "gammaValue",
										value: types_1.DataType.float
									}
								}
							},
							225: {
								name: "audio",
								container: {
									181: {
										name: "samplingFrequency",
										value: types_1.DataType.float
									},
									30901: {
										name: "outputSamplingFrequency",
										value: types_1.DataType.float
									},
									159: {
										name: "channels",
										value: types_1.DataType.uint
									},
									148: {
										name: "channels",
										value: types_1.DataType.uint
									},
									32123: {
										name: "channelPositions",
										value: types_1.DataType.binary
									},
									25188: {
										name: "bitDepth",
										value: types_1.DataType.uint
									}
								}
							},
							28032: {
								name: "contentEncodings",
								container: { 25152: {
									name: "contentEncoding",
									container: {
										20529: {
											name: "order",
											value: types_1.DataType.uint
										},
										20530: {
											name: "scope",
											value: types_1.DataType.bool
										},
										20531: {
											name: "type",
											value: types_1.DataType.uint
										},
										20532: {
											name: "contentEncoding",
											container: {
												16980: {
													name: "contentCompAlgo",
													value: types_1.DataType.uint
												},
												16981: {
													name: "contentCompSettings",
													value: types_1.DataType.binary
												}
											}
										},
										20533: {
											name: "contentEncoding",
											container: {
												18401: {
													name: "contentEncAlgo",
													value: types_1.DataType.uint
												},
												18402: {
													name: "contentEncKeyID",
													value: types_1.DataType.binary
												},
												18403: {
													name: "contentSignature ",
													value: types_1.DataType.binary
												},
												18404: {
													name: "ContentSigKeyID  ",
													value: types_1.DataType.binary
												},
												18405: {
													name: "contentSigAlgo ",
													value: types_1.DataType.uint
												},
												18406: {
													name: "contentSigHashAlgo ",
													value: types_1.DataType.uint
												}
											}
										},
										25188: {
											name: "bitDepth",
											value: types_1.DataType.uint
										}
									}
								} }
							}
						}
					} }
				},
				475249515: {
					name: "cues",
					container: { 187: {
						name: "cuePoint",
						container: {
							179: {
								name: "cueTime",
								value: types_1.DataType.uid
							},
							183: {
								name: "positions",
								container: {
									247: {
										name: "track",
										value: types_1.DataType.uint
									},
									241: {
										name: "clusterPosition",
										value: types_1.DataType.uint
									},
									21368: {
										name: "blockNumber",
										value: types_1.DataType.uint
									},
									234: {
										name: "codecState",
										value: types_1.DataType.uint
									},
									219: {
										name: "reference",
										container: {
											150: {
												name: "time",
												value: types_1.DataType.uint
											},
											151: {
												name: "cluster",
												value: types_1.DataType.uint
											},
											21343: {
												name: "number",
												value: types_1.DataType.uint
											},
											235: {
												name: "codecState",
												value: types_1.DataType.uint
											}
										}
									},
									240: {
										name: "relativePosition",
										value: types_1.DataType.uint
									}
								}
							}
						}
					} }
				},
				423732329: {
					name: "attachments",
					container: { 24999: {
						name: "attachedFiles",
						multiple: true,
						container: {
							18046: {
								name: "description",
								value: types_1.DataType.string
							},
							18030: {
								name: "name",
								value: types_1.DataType.string
							},
							18016: {
								name: "mimeType",
								value: types_1.DataType.string
							},
							18012: {
								name: "data",
								value: types_1.DataType.binary
							},
							18094: {
								name: "uid",
								value: types_1.DataType.uid
							}
						}
					} }
				},
				272869232: {
					name: "chapters",
					container: { 17849: {
						name: "editionEntry",
						container: { 182: {
							name: "chapterAtom",
							container: {
								29636: {
									name: "uid",
									value: types_1.DataType.uid
								},
								145: {
									name: "timeStart",
									value: types_1.DataType.uint
								},
								146: {
									name: "timeEnd",
									value: types_1.DataType.uid
								},
								152: {
									name: "hidden",
									value: types_1.DataType.bool
								},
								17816: {
									name: "enabled",
									value: types_1.DataType.uid
								},
								143: {
									name: "track",
									container: {
										137: {
											name: "trackNumber",
											value: types_1.DataType.uid
										},
										128: {
											name: "display",
											container: {
												133: {
													name: "string",
													value: types_1.DataType.string
												},
												17276: {
													name: "language ",
													value: types_1.DataType.string
												},
												17278: {
													name: "country ",
													value: types_1.DataType.string
												}
											}
										}
									}
								}
							}
						} }
					} }
				},
				307544935: {
					name: "tags",
					container: { 29555: {
						name: "tag",
						multiple: true,
						container: {
							25536: {
								name: "target",
								container: {
									25541: {
										name: "tagTrackUID",
										value: types_1.DataType.uid
									},
									25540: {
										name: "tagChapterUID",
										value: types_1.DataType.uint
									},
									25542: {
										name: "tagAttachmentUID",
										value: types_1.DataType.uid
									},
									25546: {
										name: "targetType",
										value: types_1.DataType.string
									},
									26826: {
										name: "targetTypeValue",
										value: types_1.DataType.uint
									},
									25545: {
										name: "tagEditionUID",
										value: types_1.DataType.uid
									}
								}
							},
							26568: {
								name: "simpleTags",
								multiple: true,
								container: {
									17827: {
										name: "name",
										value: types_1.DataType.string
									},
									17543: {
										name: "string",
										value: types_1.DataType.string
									},
									17541: {
										name: "binary",
										value: types_1.DataType.binary
									},
									17530: {
										name: "language",
										value: types_1.DataType.string
									},
									17531: {
										name: "languageIETF",
										value: types_1.DataType.string
									},
									17540: {
										name: "default",
										value: types_1.DataType.bool
									}
								}
							}
						}
					} }
				}
			}
		}
	};
}));
//#endregion
//#region node_modules/music-metadata/lib/matroska/MatroskaParser.js
var require_MatroskaParser = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.MatroskaParser = void 0;
	var token_types_1 = require_lib$2();
	var debug_1 = require_browser$3();
	var BasicParser_1 = require_BasicParser();
	var types_1 = require_types();
	var matroskaDtd = require_MatroskaDtd();
	var debug = (0, debug_1.default)("music-metadata:parser:matroska");
	/**
	* Extensible Binary Meta Language (EBML) parser
	* https://en.wikipedia.org/wiki/Extensible_Binary_Meta_Language
	* http://matroska.sourceforge.net/technical/specs/rfc/index.html
	*
	* WEBM VP8 AUDIO FILE
	*/
	var MatroskaParser = class extends BasicParser_1.BasicParser {
		constructor() {
			super();
			this.padding = 0;
			this.parserMap = /* @__PURE__ */ new Map();
			this.ebmlMaxIDLength = 4;
			this.ebmlMaxSizeLength = 8;
			this.parserMap.set(types_1.DataType.uint, (e) => this.readUint(e));
			this.parserMap.set(types_1.DataType.string, (e) => this.readString(e));
			this.parserMap.set(types_1.DataType.binary, (e) => this.readBuffer(e));
			this.parserMap.set(types_1.DataType.uid, async (e) => await this.readUint(e) === 1);
			this.parserMap.set(types_1.DataType.bool, (e) => this.readFlag(e));
			this.parserMap.set(types_1.DataType.float, (e) => this.readFloat(e));
		}
		/**
		* Initialize parser with output (metadata), input (tokenizer) & parsing options (options).
		* @param {INativeMetadataCollector} metadata Output
		* @param {ITokenizer} tokenizer Input
		* @param {IOptions} options Parsing options
		*/
		init(metadata, tokenizer, options) {
			super.init(metadata, tokenizer, options);
			return this;
		}
		async parse() {
			const matroska = await this.parseContainer(matroskaDtd.elements, this.tokenizer.fileInfo.size, []);
			this.metadata.setFormat("container", `EBML/${matroska.ebml.docType}`);
			if (matroska.segment) {
				const info = matroska.segment.info;
				if (info) {
					const timecodeScale = info.timecodeScale ? info.timecodeScale : 1e6;
					if (typeof info.duration === "number") {
						const duration = info.duration * timecodeScale / 1e9;
						this.addTag("segment:title", info.title);
						this.metadata.setFormat("duration", duration);
					}
				}
				const audioTracks = matroska.segment.tracks;
				if (audioTracks && audioTracks.entries) {
					audioTracks.entries.forEach((entry) => {
						const stream = {
							codecName: entry.codecID.replace("A_", "").replace("V_", ""),
							codecSettings: entry.codecSettings,
							flagDefault: entry.flagDefault,
							flagLacing: entry.flagLacing,
							flagEnabled: entry.flagEnabled,
							language: entry.language,
							name: entry.name,
							type: entry.trackType,
							audio: entry.audio,
							video: entry.video
						};
						this.metadata.addStreamInfo(stream);
					});
					const audioTrack = audioTracks.entries.filter((entry) => {
						return entry.trackType === types_1.TrackType.audio.valueOf();
					}).reduce((acc, cur) => {
						if (!acc) return cur;
						if (!acc.flagDefault && cur.flagDefault) return cur;
						if (cur.trackNumber && cur.trackNumber < acc.trackNumber) return cur;
						return acc;
					}, null);
					if (audioTrack) {
						this.metadata.setFormat("codec", audioTrack.codecID.replace("A_", ""));
						this.metadata.setFormat("sampleRate", audioTrack.audio.samplingFrequency);
						this.metadata.setFormat("numberOfChannels", audioTrack.audio.channels);
					}
					if (matroska.segment.tags) matroska.segment.tags.tag.forEach((tag) => {
						const target = tag.target;
						const targetType = (target === null || target === void 0 ? void 0 : target.targetTypeValue) ? types_1.TargetType[target.targetTypeValue] : (target === null || target === void 0 ? void 0 : target.targetType) ? target.targetType : "track";
						tag.simpleTags.forEach((simpleTag) => {
							const value = simpleTag.string ? simpleTag.string : simpleTag.binary;
							this.addTag(`${targetType}:${simpleTag.name}`, value);
						});
					});
					if (matroska.segment.attachments) matroska.segment.attachments.attachedFiles.filter((file) => file.mimeType.startsWith("image/")).map((file) => {
						return {
							data: file.data,
							format: file.mimeType,
							description: file.description,
							name: file.name
						};
					}).forEach((picture) => {
						this.addTag("picture", picture);
					});
				}
			}
		}
		async parseContainer(container, posDone, path) {
			const tree = {};
			while (this.tokenizer.position < posDone) {
				let element;
				try {
					element = await this.readElement();
				} catch (error) {
					if (error.message === "End-Of-Stream") break;
					throw error;
				}
				const type = container[element.id];
				if (type) {
					debug(`Element: name=${type.name}, container=${!!type.container}`);
					if (type.container) {
						const res = await this.parseContainer(type.container, element.len >= 0 ? this.tokenizer.position + element.len : -1, path.concat([type.name]));
						if (type.multiple) {
							if (!tree[type.name]) tree[type.name] = [];
							tree[type.name].push(res);
						} else tree[type.name] = res;
					} else tree[type.name] = await this.parserMap.get(type.value)(element);
				} else switch (element.id) {
					case 236:
						this.padding += element.len;
						await this.tokenizer.ignore(element.len);
						break;
					default:
						debug(`parseEbml: path=${path.join("/")}, unknown element: id=${element.id.toString(16)}`);
						this.padding += element.len;
						await this.tokenizer.ignore(element.len);
				}
			}
			return tree;
		}
		async readVintData(maxLength) {
			const msb = await this.tokenizer.peekNumber(token_types_1.UINT8);
			let mask = 128;
			let oc = 1;
			while ((msb & mask) === 0) {
				if (oc > maxLength) throw new Error("VINT value exceeding maximum size");
				++oc;
				mask >>= 1;
			}
			const id = Buffer.alloc(oc);
			await this.tokenizer.readBuffer(id);
			return id;
		}
		async readElement() {
			const id = await this.readVintData(this.ebmlMaxIDLength);
			const lenField = await this.readVintData(this.ebmlMaxSizeLength);
			lenField[0] ^= 128 >> lenField.length - 1;
			const nrLen = Math.min(6, lenField.length);
			return {
				id: id.readUIntBE(0, id.length),
				len: lenField.readUIntBE(lenField.length - nrLen, nrLen)
			};
		}
		isMaxValue(vintData) {
			if (vintData.length === this.ebmlMaxSizeLength) {
				for (let n = 1; n < this.ebmlMaxSizeLength; ++n) if (vintData[n] !== 255) return false;
				return true;
			}
			return false;
		}
		async readFloat(e) {
			switch (e.len) {
				case 0: return 0;
				case 4: return this.tokenizer.readNumber(token_types_1.Float32_BE);
				case 8: return this.tokenizer.readNumber(token_types_1.Float64_BE);
				case 10: return this.tokenizer.readNumber(token_types_1.Float64_BE);
				default: throw new Error(`Invalid IEEE-754 float length: ${e.len}`);
			}
		}
		async readFlag(e) {
			return await this.readUint(e) === 1;
		}
		async readUint(e) {
			const buf = await this.readBuffer(e);
			const nrLen = Math.min(6, e.len);
			return buf.readUIntBE(e.len - nrLen, nrLen);
		}
		async readString(e) {
			return (await this.tokenizer.readToken(new token_types_1.StringType(e.len, "utf-8"))).replace(/\00.*$/g, "");
		}
		async readBuffer(e) {
			const buf = Buffer.alloc(e.len);
			await this.tokenizer.readBuffer(buf);
			return buf;
		}
		addTag(tagId, value) {
			this.metadata.addTag("matroska", tagId, value);
		}
	};
	exports.MatroskaParser = MatroskaParser;
}));
//#endregion
//#region node_modules/music-metadata/lib/ParserFactory.js
var require_ParserFactory = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ParserFactory = exports.parseHttpContentType = void 0;
	var FileType = require_core$1();
	var ContentType = require_content_type();
	var MimeType = require_media_typer();
	var debug_1 = require_browser$3();
	var MetadataCollector_1 = require_MetadataCollector();
	var AiffParser_1 = require_AiffParser();
	var APEv2Parser_1 = require_APEv2Parser();
	var AsfParser_1 = require_AsfParser();
	var FlacParser_1 = require_FlacParser();
	var MP4Parser_1 = require_MP4Parser();
	var MpegParser_1 = require_MpegParser();
	var musepack_1 = require_musepack();
	var OggParser_1 = require_OggParser();
	var WaveParser_1 = require_WaveParser();
	var WavPackParser_1 = require_WavPackParser();
	var DsfParser_1 = require_DsfParser();
	var DsdiffParser_1 = require_DsdiffParser();
	var MatroskaParser_1 = require_MatroskaParser();
	var debug = (0, debug_1.default)("music-metadata:parser:factory");
	function parseHttpContentType(contentType) {
		const type = ContentType.parse(contentType);
		const mime = MimeType.parse(type.type);
		return {
			type: mime.type,
			subtype: mime.subtype,
			suffix: mime.suffix,
			parameters: type.parameters
		};
	}
	exports.parseHttpContentType = parseHttpContentType;
	async function parse(tokenizer, parserId, opts = {}) {
		const parser = await ParserFactory.loadParser(parserId);
		const metadata = new MetadataCollector_1.MetadataCollector(opts);
		await parser.init(metadata, tokenizer, opts).parse();
		return metadata.toCommonMetadata();
	}
	var ParserFactory = class ParserFactory {
		/**
		* Parse metadata from tokenizer
		* @param tokenizer - Tokenizer
		* @param opts - Options
		* @returns Native metadata
		*/
		static async parseOnContentType(tokenizer, opts) {
			const { mimeType, path, url } = await tokenizer.fileInfo;
			const parserId = ParserFactory.getParserIdForMimeType(mimeType) || ParserFactory.getParserIdForExtension(path) || ParserFactory.getParserIdForExtension(url);
			if (!parserId) debug("No parser found for MIME-type / extension: " + mimeType);
			return this.parse(tokenizer, parserId, opts);
		}
		static async parse(tokenizer, parserId, opts) {
			if (!parserId) {
				debug("Guess parser on content...");
				const buf = Buffer.alloc(4100);
				await tokenizer.peekBuffer(buf, { mayBeLess: true });
				if (tokenizer.fileInfo.path) parserId = this.getParserIdForExtension(tokenizer.fileInfo.path);
				if (!parserId) {
					const guessedType = await FileType.fromBuffer(buf);
					if (!guessedType) throw new Error("Failed to determine audio format");
					debug(`Guessed file type is mime=${guessedType.mime}, extension=${guessedType.ext}`);
					parserId = ParserFactory.getParserIdForMimeType(guessedType.mime);
					if (!parserId) throw new Error("Guessed MIME-type not supported: " + guessedType.mime);
				}
			}
			return parse(tokenizer, parserId, opts);
		}
		/**
		* @param filePath - Path, filename or extension to audio file
		* @return Parser sub-module name
		*/
		static getParserIdForExtension(filePath) {
			if (!filePath) return;
			switch (this.getExtension(filePath).toLocaleLowerCase() || filePath) {
				case ".mp2":
				case ".mp3":
				case ".m2a":
				case ".aac": return "mpeg";
				case ".ape": return "apev2";
				case ".mp4":
				case ".m4a":
				case ".m4b":
				case ".m4pa":
				case ".m4v":
				case ".m4r":
				case ".3gp": return "mp4";
				case ".wma":
				case ".wmv":
				case ".asf": return "asf";
				case ".flac": return "flac";
				case ".ogg":
				case ".ogv":
				case ".oga":
				case ".ogm":
				case ".ogx":
				case ".opus":
				case ".spx": return "ogg";
				case ".aif":
				case ".aiff":
				case ".aifc": return "aiff";
				case ".wav":
				case ".bwf": return "riff";
				case ".wv":
				case ".wvp": return "wavpack";
				case ".mpc": return "musepack";
				case ".dsf": return "dsf";
				case ".dff": return "dsdiff";
				case ".mka":
				case ".mkv":
				case ".mk3d":
				case ".mks":
				case ".webm": return "matroska";
			}
		}
		static async loadParser(moduleName) {
			switch (moduleName) {
				case "aiff": return new AiffParser_1.AIFFParser();
				case "adts":
				case "mpeg": return new MpegParser_1.MpegParser();
				case "apev2": return new APEv2Parser_1.APEv2Parser();
				case "asf": return new AsfParser_1.AsfParser();
				case "dsf": return new DsfParser_1.DsfParser();
				case "dsdiff": return new DsdiffParser_1.DsdiffParser();
				case "flac": return new FlacParser_1.FlacParser();
				case "mp4": return new MP4Parser_1.MP4Parser();
				case "musepack": return new musepack_1.default();
				case "ogg": return new OggParser_1.OggParser();
				case "riff": return new WaveParser_1.WaveParser();
				case "wavpack": return new WavPackParser_1.WavPackParser();
				case "matroska": return new MatroskaParser_1.MatroskaParser();
				default: throw new Error(`Unknown parser type: ${moduleName}`);
			}
		}
		static getExtension(fname) {
			const i = fname.lastIndexOf(".");
			return i === -1 ? "" : fname.slice(i);
		}
		/**
		* @param httpContentType - HTTP Content-Type, extension, path or filename
		* @returns Parser sub-module name
		*/
		static getParserIdForMimeType(httpContentType) {
			let mime;
			try {
				mime = parseHttpContentType(httpContentType);
			} catch (err) {
				debug(`Invalid HTTP Content-Type header value: ${httpContentType}`);
				return;
			}
			const subType = mime.subtype.indexOf("x-") === 0 ? mime.subtype.substring(2) : mime.subtype;
			switch (mime.type) {
				case "audio":
					switch (subType) {
						case "mp3":
						case "mpeg": return "mpeg";
						case "aac":
						case "aacp": return "adts";
						case "flac": return "flac";
						case "ape":
						case "monkeys-audio": return "apev2";
						case "mp4":
						case "m4a": return "mp4";
						case "ogg":
						case "opus":
						case "speex": return "ogg";
						case "ms-wma":
						case "ms-wmv":
						case "ms-asf": return "asf";
						case "aiff":
						case "aif":
						case "aifc": return "aiff";
						case "vnd.wave":
						case "wav":
						case "wave": return "riff";
						case "wavpack": return "wavpack";
						case "musepack": return "musepack";
						case "matroska":
						case "webm": return "matroska";
						case "dsf": return "dsf";
					}
					break;
				case "video":
					switch (subType) {
						case "ms-asf":
						case "ms-wmv": return "asf";
						case "m4v":
						case "mp4": return "mp4";
						case "ogg": return "ogg";
						case "matroska":
						case "webm": return "matroska";
					}
					break;
				case "application":
					switch (subType) {
						case "vnd.ms-asf": return "asf";
						case "ogg": return "ogg";
					}
					break;
			}
		}
	};
	exports.ParserFactory = ParserFactory;
}));
//#endregion
//#region node_modules/music-metadata/lib/common/RandomUint8ArrayReader.js
var require_RandomUint8ArrayReader = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.RandomUint8ArrayReader = void 0;
	/**
	* Provides abstract Uint8Array access via the IRandomRead interface
	*/
	var RandomUint8ArrayReader = class {
		constructor(uint8Array) {
			this.uint8Array = uint8Array;
			this.fileSize = uint8Array.length;
		}
		/**
		* Read from a given position of an abstracted file or buffer.
		* @param uint8Array - Uint8Array that the data will be written to.
		* @param offset - Offset in the buffer to start writing at.
		* @param length - Integer specifying the number of bytes to read.
		* @param position - Specifies where to begin reading from in the file.
		* @return Promise providing bytes read
		*/
		async randomRead(uint8Array, offset, length, position) {
			uint8Array.set(this.uint8Array.subarray(position, position + length), offset);
			return length;
		}
	};
	exports.RandomUint8ArrayReader = RandomUint8ArrayReader;
}));
//#endregion
//#region node_modules/music-metadata/lib/lyrics3/Lyrics3.js
var require_Lyrics3 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.getLyricsHeaderLength = exports.endTag2 = void 0;
	exports.endTag2 = "LYRICS200";
	async function getLyricsHeaderLength(reader) {
		if (reader.fileSize >= 143) {
			const buf = Buffer.alloc(15);
			await reader.randomRead(buf, 0, buf.length, reader.fileSize - 143);
			const txt = buf.toString("binary");
			if (txt.substr(6) === exports.endTag2) return parseInt(txt.substr(0, 6), 10) + 15;
		}
		return 0;
	}
	exports.getLyricsHeaderLength = getLyricsHeaderLength;
}));
//#endregion
//#region node_modules/music-metadata/lib/core.js
var require_core = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.scanAppendingHeaders = exports.selectCover = exports.ratingToStars = exports.orderTags = exports.parseFromTokenizer = exports.parseBuffer = exports.parseStream = void 0;
	var strtok3 = require_core$2();
	var ParserFactory_1 = require_ParserFactory();
	var RandomUint8ArrayReader_1 = require_RandomUint8ArrayReader();
	var APEv2Parser_1 = require_APEv2Parser();
	var ID3v1Parser_1 = require_ID3v1Parser();
	var Lyrics3_1 = require_Lyrics3();
	/**
	* Parse audio from Node Stream.Readable
	* @param stream - Stream to read the audio track from
	* @param options - Parsing options
	* @param fileInfo - File information object or MIME-type string
	* @returns Metadata
	*/
	function parseStream(stream, fileInfo, options = {}) {
		return parseFromTokenizer(strtok3.fromStream(stream, typeof fileInfo === "string" ? { mimeType: fileInfo } : fileInfo), options);
	}
	exports.parseStream = parseStream;
	/**
	* Parse audio from Node Buffer
	* @param uint8Array - Uint8Array holding audio data
	* @param fileInfo - File information object or MIME-type string
	* @param options - Parsing options
	* @returns Metadata
	* Ref: https://github.com/Borewit/strtok3/blob/e6938c81ff685074d5eb3064a11c0b03ca934c1d/src/index.ts#L15
	*/
	async function parseBuffer(uint8Array, fileInfo, options = {}) {
		await scanAppendingHeaders(new RandomUint8ArrayReader_1.RandomUint8ArrayReader(uint8Array), options);
		return parseFromTokenizer(strtok3.fromBuffer(uint8Array, typeof fileInfo === "string" ? { mimeType: fileInfo } : fileInfo), options);
	}
	exports.parseBuffer = parseBuffer;
	/**
	* Parse audio from ITokenizer source
	* @param tokenizer - Audio source implementing the tokenizer interface
	* @param options - Parsing options
	* @returns Metadata
	*/
	function parseFromTokenizer(tokenizer, options) {
		return ParserFactory_1.ParserFactory.parseOnContentType(tokenizer, options);
	}
	exports.parseFromTokenizer = parseFromTokenizer;
	/**
	* Create a dictionary ordered by their tag id (key)
	* @param nativeTags list of tags
	* @returns tags indexed by id
	*/
	function orderTags(nativeTags) {
		const tags = {};
		for (const tag of nativeTags) (tags[tag.id] = tags[tag.id] || []).push(tag.value);
		return tags;
	}
	exports.orderTags = orderTags;
	/**
	* Convert rating to 1-5 star rating
	* @param rating: Normalized rating [0..1] (common.rating[n].rating)
	* @returns Number of stars: 1, 2, 3, 4 or 5 stars
	*/
	function ratingToStars(rating) {
		return rating === void 0 ? 0 : 1 + Math.round(rating * 4);
	}
	exports.ratingToStars = ratingToStars;
	/**
	* Select most likely cover image.
	* @param pictures Usually metadata.common.picture
	* @return Cover image, if any, otherwise null
	*/
	function selectCover(pictures) {
		return pictures ? pictures.reduce((acc, cur) => {
			if (cur.name && cur.name.toLowerCase() in [
				"front",
				"cover",
				"cover (front)"
			]) return cur;
			return acc;
		}) : null;
	}
	exports.selectCover = selectCover;
	async function scanAppendingHeaders(randomReader, options = {}) {
		let apeOffset = randomReader.fileSize;
		if (await (0, ID3v1Parser_1.hasID3v1Header)(randomReader)) {
			apeOffset -= 128;
			const lyricsLen = await (0, Lyrics3_1.getLyricsHeaderLength)(randomReader);
			apeOffset -= lyricsLen;
		}
		options.apeHeader = await APEv2Parser_1.APEv2Parser.findApeFooterOffset(randomReader, apeOffset);
	}
	exports.scanAppendingHeaders = scanAppendingHeaders;
}));
//#endregion
//#region node_modules/.vite-electron-renderer/buffer.mjs
var buffer_exports = /* @__PURE__ */ __exportAll({
	Blob: () => Blob,
	Buffer: () => Buffer$1,
	File: () => File$1,
	INSPECT_MAX_BYTES: () => INSPECT_MAX_BYTES,
	SlowBuffer: () => SlowBuffer,
	atob: () => atob,
	btoa: () => btoa,
	constants: () => constants,
	default: () => keyword_default$1,
	isAscii: () => isAscii,
	isUtf8: () => isUtf8,
	kMaxLength: () => kMaxLength,
	kStringMaxLength: () => kStringMaxLength,
	resolveObjectURL: () => resolveObjectURL,
	transcode: () => transcode
});
var _M_$1, Buffer$1, SlowBuffer, transcode, isUtf8, isAscii, kMaxLength, kStringMaxLength, btoa, atob, constants, INSPECT_MAX_BYTES, Blob, resolveObjectURL, File$1, keyword_default$1;
var init_buffer = __esmMin((() => {
	_M_$1 = (init_buffer(), __toCommonJS(buffer_exports));
	Buffer$1 = _M_$1.Buffer;
	SlowBuffer = _M_$1.SlowBuffer;
	transcode = _M_$1.transcode;
	isUtf8 = _M_$1.isUtf8;
	isAscii = _M_$1.isAscii;
	kMaxLength = _M_$1.kMaxLength;
	kStringMaxLength = _M_$1.kStringMaxLength;
	btoa = _M_$1.btoa;
	atob = _M_$1.atob;
	constants = _M_$1.constants;
	INSPECT_MAX_BYTES = _M_$1.INSPECT_MAX_BYTES;
	Blob = _M_$1.Blob;
	resolveObjectURL = _M_$1.resolveObjectURL;
	File$1 = _M_$1.File;
	keyword_default$1 = _M_$1.default || _M_$1;
}));
//#endregion
//#region node_modules/readable-stream/lib/ours/primordials.js
var require_primordials = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var AggregateError = class extends Error {
		constructor(errors) {
			if (!Array.isArray(errors)) throw new TypeError(`Expected input to be an Array, got ${typeof errors}`);
			let message = "";
			for (let i = 0; i < errors.length; i++) message += `    ${errors[i].stack}\n`;
			super(message);
			this.name = "AggregateError";
			this.errors = errors;
		}
	};
	module.exports = {
		AggregateError,
		ArrayIsArray(self) {
			return Array.isArray(self);
		},
		ArrayPrototypeIncludes(self, el) {
			return self.includes(el);
		},
		ArrayPrototypeIndexOf(self, el) {
			return self.indexOf(el);
		},
		ArrayPrototypeJoin(self, sep) {
			return self.join(sep);
		},
		ArrayPrototypeMap(self, fn) {
			return self.map(fn);
		},
		ArrayPrototypePop(self, el) {
			return self.pop(el);
		},
		ArrayPrototypePush(self, el) {
			return self.push(el);
		},
		ArrayPrototypeSlice(self, start, end) {
			return self.slice(start, end);
		},
		Error,
		FunctionPrototypeCall(fn, thisArgs, ...args) {
			return fn.call(thisArgs, ...args);
		},
		FunctionPrototypeSymbolHasInstance(self, instance) {
			return Function.prototype[Symbol.hasInstance].call(self, instance);
		},
		MathFloor: Math.floor,
		Number,
		NumberIsInteger: Number.isInteger,
		NumberIsNaN: Number.isNaN,
		NumberMAX_SAFE_INTEGER: Number.MAX_SAFE_INTEGER,
		NumberMIN_SAFE_INTEGER: Number.MIN_SAFE_INTEGER,
		NumberParseInt: Number.parseInt,
		ObjectDefineProperties(self, props) {
			return Object.defineProperties(self, props);
		},
		ObjectDefineProperty(self, name, prop) {
			return Object.defineProperty(self, name, prop);
		},
		ObjectGetOwnPropertyDescriptor(self, name) {
			return Object.getOwnPropertyDescriptor(self, name);
		},
		ObjectKeys(obj) {
			return Object.keys(obj);
		},
		ObjectSetPrototypeOf(target, proto) {
			return Object.setPrototypeOf(target, proto);
		},
		Promise,
		PromisePrototypeCatch(self, fn) {
			return self.catch(fn);
		},
		PromisePrototypeThen(self, thenFn, catchFn) {
			return self.then(thenFn, catchFn);
		},
		PromiseReject(err) {
			return Promise.reject(err);
		},
		PromiseResolve(val) {
			return Promise.resolve(val);
		},
		ReflectApply: Reflect.apply,
		RegExpPrototypeTest(self, value) {
			return self.test(value);
		},
		SafeSet: Set,
		String,
		StringPrototypeSlice(self, start, end) {
			return self.slice(start, end);
		},
		StringPrototypeToLowerCase(self) {
			return self.toLowerCase();
		},
		StringPrototypeToUpperCase(self) {
			return self.toUpperCase();
		},
		StringPrototypeTrim(self) {
			return self.trim();
		},
		Symbol,
		SymbolFor: Symbol.for,
		SymbolAsyncIterator: Symbol.asyncIterator,
		SymbolHasInstance: Symbol.hasInstance,
		SymbolIterator: Symbol.iterator,
		SymbolDispose: Symbol.dispose || Symbol("Symbol.dispose"),
		SymbolAsyncDispose: Symbol.asyncDispose || Symbol("Symbol.asyncDispose"),
		TypedArrayPrototypeSet(self, buf, len) {
			return self.set(buf, len);
		},
		Boolean,
		Uint8Array
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/ours/util/inspect.js
var require_inspect = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	module.exports = {
		format(format, ...args) {
			return format.replace(/%([sdifj])/g, function(...[_unused, type]) {
				const replacement = args.shift();
				if (type === "f") return replacement.toFixed(6);
				else if (type === "j") return JSON.stringify(replacement);
				else if (type === "s" && typeof replacement === "object") return `${replacement.constructor !== Object ? replacement.constructor.name : ""} {}`.trim();
				else return replacement.toString();
			});
		},
		inspect(value) {
			switch (typeof value) {
				case "string":
					if (value.includes("'")) {
						if (!value.includes("\"")) return `"${value}"`;
						else if (!value.includes("`") && !value.includes("${")) return `\`${value}\``;
					}
					return `'${value}'`;
				case "number":
					if (isNaN(value)) return "NaN";
					else if (Object.is(value, -0)) return String(value);
					return value;
				case "bigint": return `${String(value)}n`;
				case "boolean":
				case "undefined": return String(value);
				case "object": return "{}";
			}
		}
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/ours/errors.js
var require_errors = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { format, inspect } = require_inspect();
	var { AggregateError: CustomAggregateError } = require_primordials();
	var AggregateError = globalThis.AggregateError || CustomAggregateError;
	var kIsNodeError = Symbol("kIsNodeError");
	var kTypes = [
		"string",
		"function",
		"number",
		"object",
		"Function",
		"Object",
		"boolean",
		"bigint",
		"symbol"
	];
	var classRegExp = /^([A-Z][a-z0-9]*)+$/;
	var nodeInternalPrefix = "__node_internal_";
	var codes = {};
	function assert(value, message) {
		if (!value) throw new codes.ERR_INTERNAL_ASSERTION(message);
	}
	function addNumericalSeparator(val) {
		let res = "";
		let i = val.length;
		const start = val[0] === "-" ? 1 : 0;
		for (; i >= start + 4; i -= 3) res = `_${val.slice(i - 3, i)}${res}`;
		return `${val.slice(0, i)}${res}`;
	}
	function getMessage(key, msg, args) {
		if (typeof msg === "function") {
			assert(msg.length <= args.length, `Code: ${key}; The provided arguments length (${args.length}) does not match the required ones (${msg.length}).`);
			return msg(...args);
		}
		const expectedLength = (msg.match(/%[dfijoOs]/g) || []).length;
		assert(expectedLength === args.length, `Code: ${key}; The provided arguments length (${args.length}) does not match the required ones (${expectedLength}).`);
		if (args.length === 0) return msg;
		return format(msg, ...args);
	}
	function E(code, message, Base) {
		if (!Base) Base = Error;
		class NodeError extends Base {
			constructor(...args) {
				super(getMessage(code, message, args));
			}
			toString() {
				return `${this.name} [${code}]: ${this.message}`;
			}
		}
		Object.defineProperties(NodeError.prototype, {
			name: {
				value: Base.name,
				writable: true,
				enumerable: false,
				configurable: true
			},
			toString: {
				value() {
					return `${this.name} [${code}]: ${this.message}`;
				},
				writable: true,
				enumerable: false,
				configurable: true
			}
		});
		NodeError.prototype.code = code;
		NodeError.prototype[kIsNodeError] = true;
		codes[code] = NodeError;
	}
	function hideStackFrames(fn) {
		const hidden = nodeInternalPrefix + fn.name;
		Object.defineProperty(fn, "name", { value: hidden });
		return fn;
	}
	function aggregateTwoErrors(innerError, outerError) {
		if (innerError && outerError && innerError !== outerError) {
			if (Array.isArray(outerError.errors)) {
				outerError.errors.push(innerError);
				return outerError;
			}
			const err = new AggregateError([outerError, innerError], outerError.message);
			err.code = outerError.code;
			return err;
		}
		return innerError || outerError;
	}
	var AbortError = class extends Error {
		constructor(message = "The operation was aborted", options = void 0) {
			if (options !== void 0 && typeof options !== "object") throw new codes.ERR_INVALID_ARG_TYPE("options", "Object", options);
			super(message, options);
			this.code = "ABORT_ERR";
			this.name = "AbortError";
		}
	};
	E("ERR_ASSERTION", "%s", Error);
	E("ERR_INVALID_ARG_TYPE", (name, expected, actual) => {
		assert(typeof name === "string", "'name' must be a string");
		if (!Array.isArray(expected)) expected = [expected];
		let msg = "The ";
		if (name.endsWith(" argument")) msg += `${name} `;
		else msg += `"${name}" ${name.includes(".") ? "property" : "argument"} `;
		msg += "must be ";
		const types = [];
		const instances = [];
		const other = [];
		for (const value of expected) {
			assert(typeof value === "string", "All expected entries have to be of type string");
			if (kTypes.includes(value)) types.push(value.toLowerCase());
			else if (classRegExp.test(value)) instances.push(value);
			else {
				assert(value !== "object", "The value \"object\" should be written as \"Object\"");
				other.push(value);
			}
		}
		if (instances.length > 0) {
			const pos = types.indexOf("object");
			if (pos !== -1) {
				types.splice(types, pos, 1);
				instances.push("Object");
			}
		}
		if (types.length > 0) {
			switch (types.length) {
				case 1:
					msg += `of type ${types[0]}`;
					break;
				case 2:
					msg += `one of type ${types[0]} or ${types[1]}`;
					break;
				default: {
					const last = types.pop();
					msg += `one of type ${types.join(", ")}, or ${last}`;
				}
			}
			if (instances.length > 0 || other.length > 0) msg += " or ";
		}
		if (instances.length > 0) {
			switch (instances.length) {
				case 1:
					msg += `an instance of ${instances[0]}`;
					break;
				case 2:
					msg += `an instance of ${instances[0]} or ${instances[1]}`;
					break;
				default: {
					const last = instances.pop();
					msg += `an instance of ${instances.join(", ")}, or ${last}`;
				}
			}
			if (other.length > 0) msg += " or ";
		}
		switch (other.length) {
			case 0: break;
			case 1:
				if (other[0].toLowerCase() !== other[0]) msg += "an ";
				msg += `${other[0]}`;
				break;
			case 2:
				msg += `one of ${other[0]} or ${other[1]}`;
				break;
			default: {
				const last = other.pop();
				msg += `one of ${other.join(", ")}, or ${last}`;
			}
		}
		if (actual == null) msg += `. Received ${actual}`;
		else if (typeof actual === "function" && actual.name) msg += `. Received function ${actual.name}`;
		else if (typeof actual === "object") {
			var _actual$constructor;
			if ((_actual$constructor = actual.constructor) !== null && _actual$constructor !== void 0 && _actual$constructor.name) msg += `. Received an instance of ${actual.constructor.name}`;
			else {
				const inspected = inspect(actual, { depth: -1 });
				msg += `. Received ${inspected}`;
			}
		} else {
			let inspected = inspect(actual, { colors: false });
			if (inspected.length > 25) inspected = `${inspected.slice(0, 25)}...`;
			msg += `. Received type ${typeof actual} (${inspected})`;
		}
		return msg;
	}, TypeError);
	E("ERR_INVALID_ARG_VALUE", (name, value, reason = "is invalid") => {
		let inspected = inspect(value);
		if (inspected.length > 128) inspected = inspected.slice(0, 128) + "...";
		return `The ${name.includes(".") ? "property" : "argument"} '${name}' ${reason}. Received ${inspected}`;
	}, TypeError);
	E("ERR_INVALID_RETURN_VALUE", (input, name, value) => {
		var _value$constructor;
		return `Expected ${input} to be returned from the "${name}" function but got ${value !== null && value !== void 0 && (_value$constructor = value.constructor) !== null && _value$constructor !== void 0 && _value$constructor.name ? `instance of ${value.constructor.name}` : `type ${typeof value}`}.`;
	}, TypeError);
	E("ERR_MISSING_ARGS", (...args) => {
		assert(args.length > 0, "At least one arg needs to be specified");
		let msg;
		const len = args.length;
		args = (Array.isArray(args) ? args : [args]).map((a) => `"${a}"`).join(" or ");
		switch (len) {
			case 1:
				msg += `The ${args[0]} argument`;
				break;
			case 2:
				msg += `The ${args[0]} and ${args[1]} arguments`;
				break;
			default:
				{
					const last = args.pop();
					msg += `The ${args.join(", ")}, and ${last} arguments`;
				}
				break;
		}
		return `${msg} must be specified`;
	}, TypeError);
	E("ERR_OUT_OF_RANGE", (str, range, input) => {
		assert(range, "Missing \"range\" argument");
		let received;
		if (Number.isInteger(input) && Math.abs(input) > 2 ** 32) received = addNumericalSeparator(String(input));
		else if (typeof input === "bigint") {
			received = String(input);
			const limit = BigInt(2) ** BigInt(32);
			if (input > limit || input < -limit) received = addNumericalSeparator(received);
			received += "n";
		} else received = inspect(input);
		return `The value of "${str}" is out of range. It must be ${range}. Received ${received}`;
	}, RangeError);
	E("ERR_MULTIPLE_CALLBACK", "Callback called multiple times", Error);
	E("ERR_METHOD_NOT_IMPLEMENTED", "The %s method is not implemented", Error);
	E("ERR_STREAM_ALREADY_FINISHED", "Cannot call %s after a stream was finished", Error);
	E("ERR_STREAM_CANNOT_PIPE", "Cannot pipe, not readable", Error);
	E("ERR_STREAM_DESTROYED", "Cannot call %s after a stream was destroyed", Error);
	E("ERR_STREAM_NULL_VALUES", "May not write null values to stream", TypeError);
	E("ERR_STREAM_PREMATURE_CLOSE", "Premature close", Error);
	E("ERR_STREAM_PUSH_AFTER_EOF", "stream.push() after EOF", Error);
	E("ERR_STREAM_UNSHIFT_AFTER_END_EVENT", "stream.unshift() after end event", Error);
	E("ERR_STREAM_WRITE_AFTER_END", "write after end", Error);
	E("ERR_UNKNOWN_ENCODING", "Unknown encoding: %s", TypeError);
	module.exports = {
		AbortError,
		aggregateTwoErrors: hideStackFrames(aggregateTwoErrors),
		hideStackFrames,
		codes
	};
}));
//#endregion
//#region node_modules/abort-controller/browser.js
var require_browser$2 = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { AbortController, AbortSignal } = typeof self !== "undefined" ? self : typeof window !== "undefined" ? window : void 0;
	module.exports = AbortController;
	module.exports.AbortSignal = AbortSignal;
	module.exports.default = AbortController;
}));
//#endregion
//#region node_modules/.vite-electron-renderer/events.mjs
var events_exports = /* @__PURE__ */ __exportAll({
	EventEmitter: () => EventEmitter,
	EventEmitterAsyncResource: () => EventEmitterAsyncResource,
	addAbortListener: () => addAbortListener,
	captureRejectionSymbol: () => captureRejectionSymbol,
	captureRejections: () => captureRejections,
	default: () => keyword_default,
	defaultMaxListeners: () => defaultMaxListeners,
	errorMonitor: () => errorMonitor,
	getEventListeners: () => getEventListeners,
	getMaxListeners: () => getMaxListeners,
	init: () => init,
	kMaxEventTargetListeners: () => kMaxEventTargetListeners,
	kMaxEventTargetListenersWarned: () => kMaxEventTargetListenersWarned,
	length: () => length,
	listenerCount: () => listenerCount,
	name: () => name,
	on: () => on,
	once: () => once,
	prototype: () => prototype,
	setMaxListeners: () => setMaxListeners,
	usingDomains: () => usingDomains
});
var _M_, length, name, prototype, addAbortListener, once, on, getEventListeners, getMaxListeners, listenerCount, EventEmitter, usingDomains, captureRejectionSymbol, captureRejections, EventEmitterAsyncResource, errorMonitor, defaultMaxListeners, kMaxEventTargetListeners, kMaxEventTargetListenersWarned, setMaxListeners, init, keyword_default;
var init_events = __esmMin((() => {
	_M_ = (init_events(), __toCommonJS(events_exports));
	length = _M_.length;
	name = _M_.name;
	prototype = _M_.prototype;
	addAbortListener = _M_.addAbortListener;
	once = _M_.once;
	on = _M_.on;
	getEventListeners = _M_.getEventListeners;
	getMaxListeners = _M_.getMaxListeners;
	listenerCount = _M_.listenerCount;
	EventEmitter = _M_.EventEmitter;
	usingDomains = _M_.usingDomains;
	captureRejectionSymbol = _M_.captureRejectionSymbol;
	captureRejections = _M_.captureRejections;
	EventEmitterAsyncResource = _M_.EventEmitterAsyncResource;
	errorMonitor = _M_.errorMonitor;
	defaultMaxListeners = _M_.defaultMaxListeners;
	kMaxEventTargetListeners = _M_.kMaxEventTargetListeners;
	kMaxEventTargetListenersWarned = _M_.kMaxEventTargetListenersWarned;
	setMaxListeners = _M_.setMaxListeners;
	init = _M_.init;
	keyword_default = _M_.default || _M_;
}));
//#endregion
//#region node_modules/readable-stream/lib/ours/util.js
var require_util = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var bufferModule = (init_buffer(), __toCommonJS(buffer_exports));
	var { format, inspect } = require_inspect();
	var { codes: { ERR_INVALID_ARG_TYPE } } = require_errors();
	var { kResistStopPropagation, AggregateError, SymbolDispose } = require_primordials();
	var AbortSignal = globalThis.AbortSignal || require_browser$2().AbortSignal;
	var AbortController = globalThis.AbortController || require_browser$2().AbortController;
	var AsyncFunction = Object.getPrototypeOf(async function() {}).constructor;
	var Blob = globalThis.Blob || bufferModule.Blob;
	var isBlob = typeof Blob !== "undefined" ? function isBlob(b) {
		return b instanceof Blob;
	} : function isBlob(b) {
		return false;
	};
	var validateAbortSignal = (signal, name) => {
		if (signal !== void 0 && (signal === null || typeof signal !== "object" || !("aborted" in signal))) throw new ERR_INVALID_ARG_TYPE(name, "AbortSignal", signal);
	};
	var validateFunction = (value, name) => {
		if (typeof value !== "function") throw new ERR_INVALID_ARG_TYPE(name, "Function", value);
	};
	module.exports = {
		AggregateError,
		kEmptyObject: Object.freeze({}),
		once(callback) {
			let called = false;
			return function(...args) {
				if (called) return;
				called = true;
				callback.apply(this, args);
			};
		},
		createDeferredPromise: function() {
			let resolve;
			let reject;
			return {
				promise: new Promise((res, rej) => {
					resolve = res;
					reject = rej;
				}),
				resolve,
				reject
			};
		},
		promisify(fn) {
			return new Promise((resolve, reject) => {
				fn((err, ...args) => {
					if (err) return reject(err);
					return resolve(...args);
				});
			});
		},
		debuglog() {
			return function() {};
		},
		format,
		inspect,
		types: {
			isAsyncFunction(fn) {
				return fn instanceof AsyncFunction;
			},
			isArrayBufferView(arr) {
				return ArrayBuffer.isView(arr);
			}
		},
		isBlob,
		deprecate(fn, message) {
			return fn;
		},
		addAbortListener: (init_events(), __toCommonJS(events_exports)).addAbortListener || function addAbortListener(signal, listener) {
			if (signal === void 0) throw new ERR_INVALID_ARG_TYPE("signal", "AbortSignal", signal);
			validateAbortSignal(signal, "signal");
			validateFunction(listener, "listener");
			let removeEventListener;
			if (signal.aborted) queueMicrotask(() => listener());
			else {
				signal.addEventListener("abort", listener, {
					__proto__: null,
					once: true,
					[kResistStopPropagation]: true
				});
				removeEventListener = () => {
					signal.removeEventListener("abort", listener);
				};
			}
			return {
				__proto__: null,
				[SymbolDispose]() {
					var _removeEventListener;
					(_removeEventListener = removeEventListener) === null || _removeEventListener === void 0 || _removeEventListener();
				}
			};
		},
		AbortSignalAny: AbortSignal.any || function AbortSignalAny(signals) {
			if (signals.length === 1) return signals[0];
			const ac = new AbortController();
			const abort = () => ac.abort();
			signals.forEach((signal) => {
				validateAbortSignal(signal, "signals");
				signal.addEventListener("abort", abort, { once: true });
			});
			ac.signal.addEventListener("abort", () => {
				signals.forEach((signal) => signal.removeEventListener("abort", abort));
			}, { once: true });
			return ac.signal;
		}
	};
	module.exports.promisify.custom = Symbol.for("nodejs.util.promisify.custom");
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/validators.js
var require_validators = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { ArrayIsArray, ArrayPrototypeIncludes, ArrayPrototypeJoin, ArrayPrototypeMap, NumberIsInteger, NumberIsNaN, NumberMAX_SAFE_INTEGER, NumberMIN_SAFE_INTEGER, NumberParseInt, ObjectPrototypeHasOwnProperty, RegExpPrototypeExec, String, StringPrototypeToUpperCase, StringPrototypeTrim } = require_primordials();
	var { hideStackFrames, codes: { ERR_SOCKET_BAD_PORT, ERR_INVALID_ARG_TYPE, ERR_INVALID_ARG_VALUE, ERR_OUT_OF_RANGE, ERR_UNKNOWN_SIGNAL } } = require_errors();
	var { normalizeEncoding } = require_util();
	var { isAsyncFunction, isArrayBufferView } = require_util().types;
	var signals = {};
	/**
	* @param {*} value
	* @returns {boolean}
	*/
	function isInt32(value) {
		return value === (value | 0);
	}
	/**
	* @param {*} value
	* @returns {boolean}
	*/
	function isUint32(value) {
		return value === value >>> 0;
	}
	var octalReg = /^[0-7]+$/;
	var modeDesc = "must be a 32-bit unsigned integer or an octal string";
	/**
	* Parse and validate values that will be converted into mode_t (the S_*
	* constants). Only valid numbers and octal strings are allowed. They could be
	* converted to 32-bit unsigned integers or non-negative signed integers in the
	* C++ land, but any value higher than 0o777 will result in platform-specific
	* behaviors.
	* @param {*} value Values to be validated
	* @param {string} name Name of the argument
	* @param {number} [def] If specified, will be returned for invalid values
	* @returns {number}
	*/
	function parseFileMode(value, name, def) {
		if (typeof value === "undefined") value = def;
		if (typeof value === "string") {
			if (RegExpPrototypeExec(octalReg, value) === null) throw new ERR_INVALID_ARG_VALUE(name, value, modeDesc);
			value = NumberParseInt(value, 8);
		}
		validateUint32(value, name);
		return value;
	}
	/**
	* @callback validateInteger
	* @param {*} value
	* @param {string} name
	* @param {number} [min]
	* @param {number} [max]
	* @returns {asserts value is number}
	*/
	/** @type {validateInteger} */
	var validateInteger = hideStackFrames((value, name, min = NumberMIN_SAFE_INTEGER, max = NumberMAX_SAFE_INTEGER) => {
		if (typeof value !== "number") throw new ERR_INVALID_ARG_TYPE(name, "number", value);
		if (!NumberIsInteger(value)) throw new ERR_OUT_OF_RANGE(name, "an integer", value);
		if (value < min || value > max) throw new ERR_OUT_OF_RANGE(name, `>= ${min} && <= ${max}`, value);
	});
	/**
	* @callback validateInt32
	* @param {*} value
	* @param {string} name
	* @param {number} [min]
	* @param {number} [max]
	* @returns {asserts value is number}
	*/
	/** @type {validateInt32} */
	var validateInt32 = hideStackFrames((value, name, min = -2147483648, max = 2147483647) => {
		if (typeof value !== "number") throw new ERR_INVALID_ARG_TYPE(name, "number", value);
		if (!NumberIsInteger(value)) throw new ERR_OUT_OF_RANGE(name, "an integer", value);
		if (value < min || value > max) throw new ERR_OUT_OF_RANGE(name, `>= ${min} && <= ${max}`, value);
	});
	/**
	* @callback validateUint32
	* @param {*} value
	* @param {string} name
	* @param {number|boolean} [positive=false]
	* @returns {asserts value is number}
	*/
	/** @type {validateUint32} */
	var validateUint32 = hideStackFrames((value, name, positive = false) => {
		if (typeof value !== "number") throw new ERR_INVALID_ARG_TYPE(name, "number", value);
		if (!NumberIsInteger(value)) throw new ERR_OUT_OF_RANGE(name, "an integer", value);
		const min = positive ? 1 : 0;
		const max = 4294967295;
		if (value < min || value > max) throw new ERR_OUT_OF_RANGE(name, `>= ${min} && <= ${max}`, value);
	});
	/**
	* @callback validateString
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is string}
	*/
	/** @type {validateString} */
	function validateString(value, name) {
		if (typeof value !== "string") throw new ERR_INVALID_ARG_TYPE(name, "string", value);
	}
	/**
	* @callback validateNumber
	* @param {*} value
	* @param {string} name
	* @param {number} [min]
	* @param {number} [max]
	* @returns {asserts value is number}
	*/
	/** @type {validateNumber} */
	function validateNumber(value, name, min = void 0, max) {
		if (typeof value !== "number") throw new ERR_INVALID_ARG_TYPE(name, "number", value);
		if (min != null && value < min || max != null && value > max || (min != null || max != null) && NumberIsNaN(value)) throw new ERR_OUT_OF_RANGE(name, `${min != null ? `>= ${min}` : ""}${min != null && max != null ? " && " : ""}${max != null ? `<= ${max}` : ""}`, value);
	}
	/**
	* @callback validateOneOf
	* @template T
	* @param {T} value
	* @param {string} name
	* @param {T[]} oneOf
	*/
	/** @type {validateOneOf} */
	var validateOneOf = hideStackFrames((value, name, oneOf) => {
		if (!ArrayPrototypeIncludes(oneOf, value)) throw new ERR_INVALID_ARG_VALUE(name, value, "must be one of: " + ArrayPrototypeJoin(ArrayPrototypeMap(oneOf, (v) => typeof v === "string" ? `'${v}'` : String(v)), ", "));
	});
	/**
	* @callback validateBoolean
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is boolean}
	*/
	/** @type {validateBoolean} */
	function validateBoolean(value, name) {
		if (typeof value !== "boolean") throw new ERR_INVALID_ARG_TYPE(name, "boolean", value);
	}
	/**
	* @param {any} options
	* @param {string} key
	* @param {boolean} defaultValue
	* @returns {boolean}
	*/
	function getOwnPropertyValueOrDefault(options, key, defaultValue) {
		return options == null || !ObjectPrototypeHasOwnProperty(options, key) ? defaultValue : options[key];
	}
	/**
	* @callback validateObject
	* @param {*} value
	* @param {string} name
	* @param {{
	*   allowArray?: boolean,
	*   allowFunction?: boolean,
	*   nullable?: boolean
	* }} [options]
	*/
	/** @type {validateObject} */
	var validateObject = hideStackFrames((value, name, options = null) => {
		const allowArray = getOwnPropertyValueOrDefault(options, "allowArray", false);
		const allowFunction = getOwnPropertyValueOrDefault(options, "allowFunction", false);
		if (!getOwnPropertyValueOrDefault(options, "nullable", false) && value === null || !allowArray && ArrayIsArray(value) || typeof value !== "object" && (!allowFunction || typeof value !== "function")) throw new ERR_INVALID_ARG_TYPE(name, "Object", value);
	});
	/**
	* @callback validateDictionary - We are using the Web IDL Standard definition
	*                                of "dictionary" here, which means any value
	*                                whose Type is either Undefined, Null, or
	*                                Object (which includes functions).
	* @param {*} value
	* @param {string} name
	* @see https://webidl.spec.whatwg.org/#es-dictionary
	* @see https://tc39.es/ecma262/#table-typeof-operator-results
	*/
	/** @type {validateDictionary} */
	var validateDictionary = hideStackFrames((value, name) => {
		if (value != null && typeof value !== "object" && typeof value !== "function") throw new ERR_INVALID_ARG_TYPE(name, "a dictionary", value);
	});
	/**
	* @callback validateArray
	* @param {*} value
	* @param {string} name
	* @param {number} [minLength]
	* @returns {asserts value is any[]}
	*/
	/** @type {validateArray} */
	var validateArray = hideStackFrames((value, name, minLength = 0) => {
		if (!ArrayIsArray(value)) throw new ERR_INVALID_ARG_TYPE(name, "Array", value);
		if (value.length < minLength) throw new ERR_INVALID_ARG_VALUE(name, value, `must be longer than ${minLength}`);
	});
	/**
	* @callback validateStringArray
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is string[]}
	*/
	/** @type {validateStringArray} */
	function validateStringArray(value, name) {
		validateArray(value, name);
		for (let i = 0; i < value.length; i++) validateString(value[i], `${name}[${i}]`);
	}
	/**
	* @callback validateBooleanArray
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is boolean[]}
	*/
	/** @type {validateBooleanArray} */
	function validateBooleanArray(value, name) {
		validateArray(value, name);
		for (let i = 0; i < value.length; i++) validateBoolean(value[i], `${name}[${i}]`);
	}
	/**
	* @callback validateAbortSignalArray
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is AbortSignal[]}
	*/
	/** @type {validateAbortSignalArray} */
	function validateAbortSignalArray(value, name) {
		validateArray(value, name);
		for (let i = 0; i < value.length; i++) {
			const signal = value[i];
			const indexedName = `${name}[${i}]`;
			if (signal == null) throw new ERR_INVALID_ARG_TYPE(indexedName, "AbortSignal", signal);
			validateAbortSignal(signal, indexedName);
		}
	}
	/**
	* @param {*} signal
	* @param {string} [name='signal']
	* @returns {asserts signal is keyof signals}
	*/
	function validateSignalName(signal, name = "signal") {
		validateString(signal, name);
		if (signals[signal] === void 0) {
			if (signals[StringPrototypeToUpperCase(signal)] !== void 0) throw new ERR_UNKNOWN_SIGNAL(signal + " (signals must use all capital letters)");
			throw new ERR_UNKNOWN_SIGNAL(signal);
		}
	}
	/**
	* @callback validateBuffer
	* @param {*} buffer
	* @param {string} [name='buffer']
	* @returns {asserts buffer is ArrayBufferView}
	*/
	/** @type {validateBuffer} */
	var validateBuffer = hideStackFrames((buffer, name = "buffer") => {
		if (!isArrayBufferView(buffer)) throw new ERR_INVALID_ARG_TYPE(name, [
			"Buffer",
			"TypedArray",
			"DataView"
		], buffer);
	});
	/**
	* @param {string} data
	* @param {string} encoding
	*/
	function validateEncoding(data, encoding) {
		const normalizedEncoding = normalizeEncoding(encoding);
		const length = data.length;
		if (normalizedEncoding === "hex" && length % 2 !== 0) throw new ERR_INVALID_ARG_VALUE("encoding", encoding, `is invalid for data of length ${length}`);
	}
	/**
	* Check that the port number is not NaN when coerced to a number,
	* is an integer and that it falls within the legal range of port numbers.
	* @param {*} port
	* @param {string} [name='Port']
	* @param {boolean} [allowZero=true]
	* @returns {number}
	*/
	function validatePort(port, name = "Port", allowZero = true) {
		if (typeof port !== "number" && typeof port !== "string" || typeof port === "string" && StringPrototypeTrim(port).length === 0 || +port !== +port >>> 0 || port > 65535 || port === 0 && !allowZero) throw new ERR_SOCKET_BAD_PORT(name, port, allowZero);
		return port | 0;
	}
	/**
	* @callback validateAbortSignal
	* @param {*} signal
	* @param {string} name
	*/
	/** @type {validateAbortSignal} */
	var validateAbortSignal = hideStackFrames((signal, name) => {
		if (signal !== void 0 && (signal === null || typeof signal !== "object" || !("aborted" in signal))) throw new ERR_INVALID_ARG_TYPE(name, "AbortSignal", signal);
	});
	/**
	* @callback validateFunction
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is Function}
	*/
	/** @type {validateFunction} */
	var validateFunction = hideStackFrames((value, name) => {
		if (typeof value !== "function") throw new ERR_INVALID_ARG_TYPE(name, "Function", value);
	});
	/**
	* @callback validatePlainFunction
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is Function}
	*/
	/** @type {validatePlainFunction} */
	var validatePlainFunction = hideStackFrames((value, name) => {
		if (typeof value !== "function" || isAsyncFunction(value)) throw new ERR_INVALID_ARG_TYPE(name, "Function", value);
	});
	/**
	* @callback validateUndefined
	* @param {*} value
	* @param {string} name
	* @returns {asserts value is undefined}
	*/
	/** @type {validateUndefined} */
	var validateUndefined = hideStackFrames((value, name) => {
		if (value !== void 0) throw new ERR_INVALID_ARG_TYPE(name, "undefined", value);
	});
	/**
	* @template T
	* @param {T} value
	* @param {string} name
	* @param {T[]} union
	*/
	function validateUnion(value, name, union) {
		if (!ArrayPrototypeIncludes(union, value)) throw new ERR_INVALID_ARG_TYPE(name, `('${ArrayPrototypeJoin(union, "|")}')`, value);
	}
	var linkValueRegExp = /^(?:<[^>]*>)(?:\s*;\s*[^;"\s]+(?:=(")?[^;"\s]*\1)?)*$/;
	/**
	* @param {any} value
	* @param {string} name
	*/
	function validateLinkHeaderFormat(value, name) {
		if (typeof value === "undefined" || !RegExpPrototypeExec(linkValueRegExp, value)) throw new ERR_INVALID_ARG_VALUE(name, value, "must be an array or string of format \"</styles.css>; rel=preload; as=style\"");
	}
	/**
	* @param {any} hints
	* @return {string}
	*/
	function validateLinkHeaderValue(hints) {
		if (typeof hints === "string") {
			validateLinkHeaderFormat(hints, "hints");
			return hints;
		} else if (ArrayIsArray(hints)) {
			const hintsLength = hints.length;
			let result = "";
			if (hintsLength === 0) return result;
			for (let i = 0; i < hintsLength; i++) {
				const link = hints[i];
				validateLinkHeaderFormat(link, "hints");
				result += link;
				if (i !== hintsLength - 1) result += ", ";
			}
			return result;
		}
		throw new ERR_INVALID_ARG_VALUE("hints", hints, "must be an array or string of format \"</styles.css>; rel=preload; as=style\"");
	}
	module.exports = {
		isInt32,
		isUint32,
		parseFileMode,
		validateArray,
		validateStringArray,
		validateBooleanArray,
		validateAbortSignalArray,
		validateBoolean,
		validateBuffer,
		validateDictionary,
		validateEncoding,
		validateFunction,
		validateInt32,
		validateInteger,
		validateNumber,
		validateObject,
		validateOneOf,
		validatePlainFunction,
		validatePort,
		validateSignalName,
		validateString,
		validateUint32,
		validateUndefined,
		validateUnion,
		validateAbortSignal,
		validateLinkHeaderValue
	};
}));
//#endregion
//#region node_modules/process/browser.js
var require_browser$1 = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = module.exports = {};
	var cachedSetTimeout;
	var cachedClearTimeout;
	function defaultSetTimout() {
		throw new Error("setTimeout has not been defined");
	}
	function defaultClearTimeout() {
		throw new Error("clearTimeout has not been defined");
	}
	(function() {
		try {
			if (typeof setTimeout === "function") cachedSetTimeout = setTimeout;
			else cachedSetTimeout = defaultSetTimout;
		} catch (e) {
			cachedSetTimeout = defaultSetTimout;
		}
		try {
			if (typeof clearTimeout === "function") cachedClearTimeout = clearTimeout;
			else cachedClearTimeout = defaultClearTimeout;
		} catch (e) {
			cachedClearTimeout = defaultClearTimeout;
		}
	})();
	function runTimeout(fun) {
		if (cachedSetTimeout === setTimeout) return setTimeout(fun, 0);
		if ((cachedSetTimeout === defaultSetTimout || !cachedSetTimeout) && setTimeout) {
			cachedSetTimeout = setTimeout;
			return setTimeout(fun, 0);
		}
		try {
			return cachedSetTimeout(fun, 0);
		} catch (e) {
			try {
				return cachedSetTimeout.call(null, fun, 0);
			} catch (e) {
				return cachedSetTimeout.call(this, fun, 0);
			}
		}
	}
	function runClearTimeout(marker) {
		if (cachedClearTimeout === clearTimeout) return clearTimeout(marker);
		if ((cachedClearTimeout === defaultClearTimeout || !cachedClearTimeout) && clearTimeout) {
			cachedClearTimeout = clearTimeout;
			return clearTimeout(marker);
		}
		try {
			return cachedClearTimeout(marker);
		} catch (e) {
			try {
				return cachedClearTimeout.call(null, marker);
			} catch (e) {
				return cachedClearTimeout.call(this, marker);
			}
		}
	}
	var queue = [];
	var draining = false;
	var currentQueue;
	var queueIndex = -1;
	function cleanUpNextTick() {
		if (!draining || !currentQueue) return;
		draining = false;
		if (currentQueue.length) queue = currentQueue.concat(queue);
		else queueIndex = -1;
		if (queue.length) drainQueue();
	}
	function drainQueue() {
		if (draining) return;
		var timeout = runTimeout(cleanUpNextTick);
		draining = true;
		var len = queue.length;
		while (len) {
			currentQueue = queue;
			queue = [];
			while (++queueIndex < len) if (currentQueue) currentQueue[queueIndex].run();
			queueIndex = -1;
			len = queue.length;
		}
		currentQueue = null;
		draining = false;
		runClearTimeout(timeout);
	}
	process.nextTick = function(fun) {
		var args = new Array(arguments.length - 1);
		if (arguments.length > 1) for (var i = 1; i < arguments.length; i++) args[i - 1] = arguments[i];
		queue.push(new Item(fun, args));
		if (queue.length === 1 && !draining) runTimeout(drainQueue);
	};
	function Item(fun, array) {
		this.fun = fun;
		this.array = array;
	}
	Item.prototype.run = function() {
		this.fun.apply(null, this.array);
	};
	process.title = "browser";
	process.browser = true;
	process.env = {};
	process.argv = [];
	process.version = "";
	process.versions = {};
	function noop() {}
	process.on = noop;
	process.addListener = noop;
	process.once = noop;
	process.off = noop;
	process.removeListener = noop;
	process.removeAllListeners = noop;
	process.emit = noop;
	process.prependListener = noop;
	process.prependOnceListener = noop;
	process.listeners = function(name) {
		return [];
	};
	process.binding = function(name) {
		throw new Error("process.binding is not supported");
	};
	process.cwd = function() {
		return "/";
	};
	process.chdir = function(dir) {
		throw new Error("process.chdir is not supported");
	};
	process.umask = function() {
		return 0;
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/utils.js
var require_utils = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { SymbolAsyncIterator, SymbolIterator, SymbolFor } = require_primordials();
	var kIsDestroyed = SymbolFor("nodejs.stream.destroyed");
	var kIsErrored = SymbolFor("nodejs.stream.errored");
	var kIsReadable = SymbolFor("nodejs.stream.readable");
	var kIsWritable = SymbolFor("nodejs.stream.writable");
	var kIsDisturbed = SymbolFor("nodejs.stream.disturbed");
	var kIsClosedPromise = SymbolFor("nodejs.webstream.isClosedPromise");
	var kControllerErrorFunction = SymbolFor("nodejs.webstream.controllerErrorFunction");
	function isReadableNodeStream(obj, strict = false) {
		var _obj$_readableState;
		return !!(obj && typeof obj.pipe === "function" && typeof obj.on === "function" && (!strict || typeof obj.pause === "function" && typeof obj.resume === "function") && (!obj._writableState || ((_obj$_readableState = obj._readableState) === null || _obj$_readableState === void 0 ? void 0 : _obj$_readableState.readable) !== false) && (!obj._writableState || obj._readableState));
	}
	function isWritableNodeStream(obj) {
		var _obj$_writableState;
		return !!(obj && typeof obj.write === "function" && typeof obj.on === "function" && (!obj._readableState || ((_obj$_writableState = obj._writableState) === null || _obj$_writableState === void 0 ? void 0 : _obj$_writableState.writable) !== false));
	}
	function isDuplexNodeStream(obj) {
		return !!(obj && typeof obj.pipe === "function" && obj._readableState && typeof obj.on === "function" && typeof obj.write === "function");
	}
	function isNodeStream(obj) {
		return obj && (obj._readableState || obj._writableState || typeof obj.write === "function" && typeof obj.on === "function" || typeof obj.pipe === "function" && typeof obj.on === "function");
	}
	function isReadableStream(obj) {
		return !!(obj && !isNodeStream(obj) && typeof obj.pipeThrough === "function" && typeof obj.getReader === "function" && typeof obj.cancel === "function");
	}
	function isWritableStream(obj) {
		return !!(obj && !isNodeStream(obj) && typeof obj.getWriter === "function" && typeof obj.abort === "function");
	}
	function isTransformStream(obj) {
		return !!(obj && !isNodeStream(obj) && typeof obj.readable === "object" && typeof obj.writable === "object");
	}
	function isWebStream(obj) {
		return isReadableStream(obj) || isWritableStream(obj) || isTransformStream(obj);
	}
	function isIterable(obj, isAsync) {
		if (obj == null) return false;
		if (isAsync === true) return typeof obj[SymbolAsyncIterator] === "function";
		if (isAsync === false) return typeof obj[SymbolIterator] === "function";
		return typeof obj[SymbolAsyncIterator] === "function" || typeof obj[SymbolIterator] === "function";
	}
	function isDestroyed(stream) {
		if (!isNodeStream(stream)) return null;
		const wState = stream._writableState;
		const rState = stream._readableState;
		const state = wState || rState;
		return !!(stream.destroyed || stream[kIsDestroyed] || state !== null && state !== void 0 && state.destroyed);
	}
	function isWritableEnded(stream) {
		if (!isWritableNodeStream(stream)) return null;
		if (stream.writableEnded === true) return true;
		const wState = stream._writableState;
		if (wState !== null && wState !== void 0 && wState.errored) return false;
		if (typeof (wState === null || wState === void 0 ? void 0 : wState.ended) !== "boolean") return null;
		return wState.ended;
	}
	function isWritableFinished(stream, strict) {
		if (!isWritableNodeStream(stream)) return null;
		if (stream.writableFinished === true) return true;
		const wState = stream._writableState;
		if (wState !== null && wState !== void 0 && wState.errored) return false;
		if (typeof (wState === null || wState === void 0 ? void 0 : wState.finished) !== "boolean") return null;
		return !!(wState.finished || strict === false && wState.ended === true && wState.length === 0);
	}
	function isReadableEnded(stream) {
		if (!isReadableNodeStream(stream)) return null;
		if (stream.readableEnded === true) return true;
		const rState = stream._readableState;
		if (!rState || rState.errored) return false;
		if (typeof (rState === null || rState === void 0 ? void 0 : rState.ended) !== "boolean") return null;
		return rState.ended;
	}
	function isReadableFinished(stream, strict) {
		if (!isReadableNodeStream(stream)) return null;
		const rState = stream._readableState;
		if (rState !== null && rState !== void 0 && rState.errored) return false;
		if (typeof (rState === null || rState === void 0 ? void 0 : rState.endEmitted) !== "boolean") return null;
		return !!(rState.endEmitted || strict === false && rState.ended === true && rState.length === 0);
	}
	function isReadable(stream) {
		if (stream && stream[kIsReadable] != null) return stream[kIsReadable];
		if (typeof (stream === null || stream === void 0 ? void 0 : stream.readable) !== "boolean") return null;
		if (isDestroyed(stream)) return false;
		return isReadableNodeStream(stream) && stream.readable && !isReadableFinished(stream);
	}
	function isWritable(stream) {
		if (stream && stream[kIsWritable] != null) return stream[kIsWritable];
		if (typeof (stream === null || stream === void 0 ? void 0 : stream.writable) !== "boolean") return null;
		if (isDestroyed(stream)) return false;
		return isWritableNodeStream(stream) && stream.writable && !isWritableEnded(stream);
	}
	function isFinished(stream, opts) {
		if (!isNodeStream(stream)) return null;
		if (isDestroyed(stream)) return true;
		if ((opts === null || opts === void 0 ? void 0 : opts.readable) !== false && isReadable(stream)) return false;
		if ((opts === null || opts === void 0 ? void 0 : opts.writable) !== false && isWritable(stream)) return false;
		return true;
	}
	function isWritableErrored(stream) {
		var _stream$_writableStat, _stream$_writableStat2;
		if (!isNodeStream(stream)) return null;
		if (stream.writableErrored) return stream.writableErrored;
		return (_stream$_writableStat = (_stream$_writableStat2 = stream._writableState) === null || _stream$_writableStat2 === void 0 ? void 0 : _stream$_writableStat2.errored) !== null && _stream$_writableStat !== void 0 ? _stream$_writableStat : null;
	}
	function isReadableErrored(stream) {
		var _stream$_readableStat, _stream$_readableStat2;
		if (!isNodeStream(stream)) return null;
		if (stream.readableErrored) return stream.readableErrored;
		return (_stream$_readableStat = (_stream$_readableStat2 = stream._readableState) === null || _stream$_readableStat2 === void 0 ? void 0 : _stream$_readableStat2.errored) !== null && _stream$_readableStat !== void 0 ? _stream$_readableStat : null;
	}
	function isClosed(stream) {
		if (!isNodeStream(stream)) return null;
		if (typeof stream.closed === "boolean") return stream.closed;
		const wState = stream._writableState;
		const rState = stream._readableState;
		if (typeof (wState === null || wState === void 0 ? void 0 : wState.closed) === "boolean" || typeof (rState === null || rState === void 0 ? void 0 : rState.closed) === "boolean") return (wState === null || wState === void 0 ? void 0 : wState.closed) || (rState === null || rState === void 0 ? void 0 : rState.closed);
		if (typeof stream._closed === "boolean" && isOutgoingMessage(stream)) return stream._closed;
		return null;
	}
	function isOutgoingMessage(stream) {
		return typeof stream._closed === "boolean" && typeof stream._defaultKeepAlive === "boolean" && typeof stream._removedConnection === "boolean" && typeof stream._removedContLen === "boolean";
	}
	function isServerResponse(stream) {
		return typeof stream._sent100 === "boolean" && isOutgoingMessage(stream);
	}
	function isServerRequest(stream) {
		var _stream$req;
		return typeof stream._consuming === "boolean" && typeof stream._dumped === "boolean" && ((_stream$req = stream.req) === null || _stream$req === void 0 ? void 0 : _stream$req.upgradeOrConnect) === void 0;
	}
	function willEmitClose(stream) {
		if (!isNodeStream(stream)) return null;
		const wState = stream._writableState;
		const rState = stream._readableState;
		const state = wState || rState;
		return !state && isServerResponse(stream) || !!(state && state.autoDestroy && state.emitClose && state.closed === false);
	}
	function isDisturbed(stream) {
		var _stream$kIsDisturbed;
		return !!(stream && ((_stream$kIsDisturbed = stream[kIsDisturbed]) !== null && _stream$kIsDisturbed !== void 0 ? _stream$kIsDisturbed : stream.readableDidRead || stream.readableAborted));
	}
	function isErrored(stream) {
		var _ref, _ref2, _ref3, _ref4, _ref5, _stream$kIsErrored, _stream$_readableStat3, _stream$_writableStat3, _stream$_readableStat4, _stream$_writableStat4;
		return !!(stream && ((_ref = (_ref2 = (_ref3 = (_ref4 = (_ref5 = (_stream$kIsErrored = stream[kIsErrored]) !== null && _stream$kIsErrored !== void 0 ? _stream$kIsErrored : stream.readableErrored) !== null && _ref5 !== void 0 ? _ref5 : stream.writableErrored) !== null && _ref4 !== void 0 ? _ref4 : (_stream$_readableStat3 = stream._readableState) === null || _stream$_readableStat3 === void 0 ? void 0 : _stream$_readableStat3.errorEmitted) !== null && _ref3 !== void 0 ? _ref3 : (_stream$_writableStat3 = stream._writableState) === null || _stream$_writableStat3 === void 0 ? void 0 : _stream$_writableStat3.errorEmitted) !== null && _ref2 !== void 0 ? _ref2 : (_stream$_readableStat4 = stream._readableState) === null || _stream$_readableStat4 === void 0 ? void 0 : _stream$_readableStat4.errored) !== null && _ref !== void 0 ? _ref : (_stream$_writableStat4 = stream._writableState) === null || _stream$_writableStat4 === void 0 ? void 0 : _stream$_writableStat4.errored));
	}
	module.exports = {
		isDestroyed,
		kIsDestroyed,
		isDisturbed,
		kIsDisturbed,
		isErrored,
		kIsErrored,
		isReadable,
		kIsReadable,
		kIsClosedPromise,
		kControllerErrorFunction,
		kIsWritable,
		isClosed,
		isDuplexNodeStream,
		isFinished,
		isIterable,
		isReadableNodeStream,
		isReadableStream,
		isReadableEnded,
		isReadableFinished,
		isReadableErrored,
		isNodeStream,
		isWebStream,
		isWritable,
		isWritableNodeStream,
		isWritableStream,
		isWritableEnded,
		isWritableFinished,
		isWritableErrored,
		isServerRequest,
		isServerResponse,
		willEmitClose,
		isTransformStream
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/end-of-stream.js
var require_end_of_stream = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var { AbortError, codes } = require_errors();
	var { ERR_INVALID_ARG_TYPE, ERR_STREAM_PREMATURE_CLOSE } = codes;
	var { kEmptyObject, once } = require_util();
	var { validateAbortSignal, validateFunction, validateObject, validateBoolean } = require_validators();
	var { Promise, PromisePrototypeThen, SymbolDispose } = require_primordials();
	var { isClosed, isReadable, isReadableNodeStream, isReadableStream, isReadableFinished, isReadableErrored, isWritable, isWritableNodeStream, isWritableStream, isWritableFinished, isWritableErrored, isNodeStream, willEmitClose: _willEmitClose, kIsClosedPromise } = require_utils();
	var addAbortListener;
	function isRequest(stream) {
		return stream.setHeader && typeof stream.abort === "function";
	}
	var nop = () => {};
	function eos(stream, options, callback) {
		var _options$readable, _options$writable;
		if (arguments.length === 2) {
			callback = options;
			options = kEmptyObject;
		} else if (options == null) options = kEmptyObject;
		else validateObject(options, "options");
		validateFunction(callback, "callback");
		validateAbortSignal(options.signal, "options.signal");
		callback = once(callback);
		if (isReadableStream(stream) || isWritableStream(stream)) return eosWeb(stream, options, callback);
		if (!isNodeStream(stream)) throw new ERR_INVALID_ARG_TYPE("stream", [
			"ReadableStream",
			"WritableStream",
			"Stream"
		], stream);
		const readable = (_options$readable = options.readable) !== null && _options$readable !== void 0 ? _options$readable : isReadableNodeStream(stream);
		const writable = (_options$writable = options.writable) !== null && _options$writable !== void 0 ? _options$writable : isWritableNodeStream(stream);
		const wState = stream._writableState;
		const rState = stream._readableState;
		const onlegacyfinish = () => {
			if (!stream.writable) onfinish();
		};
		let willEmitClose = _willEmitClose(stream) && isReadableNodeStream(stream) === readable && isWritableNodeStream(stream) === writable;
		let writableFinished = isWritableFinished(stream, false);
		const onfinish = () => {
			writableFinished = true;
			if (stream.destroyed) willEmitClose = false;
			if (willEmitClose && (!stream.readable || readable)) return;
			if (!readable || readableFinished) callback.call(stream);
		};
		let readableFinished = isReadableFinished(stream, false);
		const onend = () => {
			readableFinished = true;
			if (stream.destroyed) willEmitClose = false;
			if (willEmitClose && (!stream.writable || writable)) return;
			if (!writable || writableFinished) callback.call(stream);
		};
		const onerror = (err) => {
			callback.call(stream, err);
		};
		let closed = isClosed(stream);
		const onclose = () => {
			closed = true;
			const errored = isWritableErrored(stream) || isReadableErrored(stream);
			if (errored && typeof errored !== "boolean") return callback.call(stream, errored);
			if (readable && !readableFinished && isReadableNodeStream(stream, true)) {
				if (!isReadableFinished(stream, false)) return callback.call(stream, new ERR_STREAM_PREMATURE_CLOSE());
			}
			if (writable && !writableFinished) {
				if (!isWritableFinished(stream, false)) return callback.call(stream, new ERR_STREAM_PREMATURE_CLOSE());
			}
			callback.call(stream);
		};
		const onclosed = () => {
			closed = true;
			const errored = isWritableErrored(stream) || isReadableErrored(stream);
			if (errored && typeof errored !== "boolean") return callback.call(stream, errored);
			callback.call(stream);
		};
		const onrequest = () => {
			stream.req.on("finish", onfinish);
		};
		if (isRequest(stream)) {
			stream.on("complete", onfinish);
			if (!willEmitClose) stream.on("abort", onclose);
			if (stream.req) onrequest();
			else stream.on("request", onrequest);
		} else if (writable && !wState) {
			stream.on("end", onlegacyfinish);
			stream.on("close", onlegacyfinish);
		}
		if (!willEmitClose && typeof stream.aborted === "boolean") stream.on("aborted", onclose);
		stream.on("end", onend);
		stream.on("finish", onfinish);
		if (options.error !== false) stream.on("error", onerror);
		stream.on("close", onclose);
		if (closed) process.nextTick(onclose);
		else if (wState !== null && wState !== void 0 && wState.errorEmitted || rState !== null && rState !== void 0 && rState.errorEmitted) {
			if (!willEmitClose) process.nextTick(onclosed);
		} else if (!readable && (!willEmitClose || isReadable(stream)) && (writableFinished || isWritable(stream) === false)) process.nextTick(onclosed);
		else if (!writable && (!willEmitClose || isWritable(stream)) && (readableFinished || isReadable(stream) === false)) process.nextTick(onclosed);
		else if (rState && stream.req && stream.aborted) process.nextTick(onclosed);
		const cleanup = () => {
			callback = nop;
			stream.removeListener("aborted", onclose);
			stream.removeListener("complete", onfinish);
			stream.removeListener("abort", onclose);
			stream.removeListener("request", onrequest);
			if (stream.req) stream.req.removeListener("finish", onfinish);
			stream.removeListener("end", onlegacyfinish);
			stream.removeListener("close", onlegacyfinish);
			stream.removeListener("finish", onfinish);
			stream.removeListener("end", onend);
			stream.removeListener("error", onerror);
			stream.removeListener("close", onclose);
		};
		if (options.signal && !closed) {
			const abort = () => {
				const endCallback = callback;
				cleanup();
				endCallback.call(stream, new AbortError(void 0, { cause: options.signal.reason }));
			};
			if (options.signal.aborted) process.nextTick(abort);
			else {
				addAbortListener = addAbortListener || require_util().addAbortListener;
				const disposable = addAbortListener(options.signal, abort);
				const originalCallback = callback;
				callback = once((...args) => {
					disposable[SymbolDispose]();
					originalCallback.apply(stream, args);
				});
			}
		}
		return cleanup;
	}
	function eosWeb(stream, options, callback) {
		let isAborted = false;
		let abort = nop;
		if (options.signal) {
			abort = () => {
				isAborted = true;
				callback.call(stream, new AbortError(void 0, { cause: options.signal.reason }));
			};
			if (options.signal.aborted) process.nextTick(abort);
			else {
				addAbortListener = addAbortListener || require_util().addAbortListener;
				const disposable = addAbortListener(options.signal, abort);
				const originalCallback = callback;
				callback = once((...args) => {
					disposable[SymbolDispose]();
					originalCallback.apply(stream, args);
				});
			}
		}
		const resolverFn = (...args) => {
			if (!isAborted) process.nextTick(() => callback.apply(stream, args));
		};
		PromisePrototypeThen(stream[kIsClosedPromise].promise, resolverFn, resolverFn);
		return nop;
	}
	function finished(stream, opts) {
		var _opts;
		let autoCleanup = false;
		if (opts === null) opts = kEmptyObject;
		if ((_opts = opts) !== null && _opts !== void 0 && _opts.cleanup) {
			validateBoolean(opts.cleanup, "cleanup");
			autoCleanup = opts.cleanup;
		}
		return new Promise((resolve, reject) => {
			const cleanup = eos(stream, opts, (err) => {
				if (autoCleanup) cleanup();
				if (err) reject(err);
				else resolve();
			});
		});
	}
	module.exports = eos;
	module.exports.finished = finished;
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/destroy.js
var require_destroy = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var { aggregateTwoErrors, codes: { ERR_MULTIPLE_CALLBACK }, AbortError } = require_errors();
	var { Symbol } = require_primordials();
	var { kIsDestroyed, isDestroyed, isFinished, isServerRequest } = require_utils();
	var kDestroy = Symbol("kDestroy");
	var kConstruct = Symbol("kConstruct");
	function checkError(err, w, r) {
		if (err) {
			err.stack;
			if (w && !w.errored) w.errored = err;
			if (r && !r.errored) r.errored = err;
		}
	}
	function destroy(err, cb) {
		const r = this._readableState;
		const w = this._writableState;
		const s = w || r;
		if (w !== null && w !== void 0 && w.destroyed || r !== null && r !== void 0 && r.destroyed) {
			if (typeof cb === "function") cb();
			return this;
		}
		checkError(err, w, r);
		if (w) w.destroyed = true;
		if (r) r.destroyed = true;
		if (!s.constructed) this.once(kDestroy, function(er) {
			_destroy(this, aggregateTwoErrors(er, err), cb);
		});
		else _destroy(this, err, cb);
		return this;
	}
	function _destroy(self, err, cb) {
		let called = false;
		function onDestroy(err) {
			if (called) return;
			called = true;
			const r = self._readableState;
			const w = self._writableState;
			checkError(err, w, r);
			if (w) w.closed = true;
			if (r) r.closed = true;
			if (typeof cb === "function") cb(err);
			if (err) process.nextTick(emitErrorCloseNT, self, err);
			else process.nextTick(emitCloseNT, self);
		}
		try {
			self._destroy(err || null, onDestroy);
		} catch (err) {
			onDestroy(err);
		}
	}
	function emitErrorCloseNT(self, err) {
		emitErrorNT(self, err);
		emitCloseNT(self);
	}
	function emitCloseNT(self) {
		const r = self._readableState;
		const w = self._writableState;
		if (w) w.closeEmitted = true;
		if (r) r.closeEmitted = true;
		if (w !== null && w !== void 0 && w.emitClose || r !== null && r !== void 0 && r.emitClose) self.emit("close");
	}
	function emitErrorNT(self, err) {
		const r = self._readableState;
		const w = self._writableState;
		if (w !== null && w !== void 0 && w.errorEmitted || r !== null && r !== void 0 && r.errorEmitted) return;
		if (w) w.errorEmitted = true;
		if (r) r.errorEmitted = true;
		self.emit("error", err);
	}
	function undestroy() {
		const r = this._readableState;
		const w = this._writableState;
		if (r) {
			r.constructed = true;
			r.closed = false;
			r.closeEmitted = false;
			r.destroyed = false;
			r.errored = null;
			r.errorEmitted = false;
			r.reading = false;
			r.ended = r.readable === false;
			r.endEmitted = r.readable === false;
		}
		if (w) {
			w.constructed = true;
			w.destroyed = false;
			w.closed = false;
			w.closeEmitted = false;
			w.errored = null;
			w.errorEmitted = false;
			w.finalCalled = false;
			w.prefinished = false;
			w.ended = w.writable === false;
			w.ending = w.writable === false;
			w.finished = w.writable === false;
		}
	}
	function errorOrDestroy(stream, err, sync) {
		const r = stream._readableState;
		const w = stream._writableState;
		if (w !== null && w !== void 0 && w.destroyed || r !== null && r !== void 0 && r.destroyed) return this;
		if (r !== null && r !== void 0 && r.autoDestroy || w !== null && w !== void 0 && w.autoDestroy) stream.destroy(err);
		else if (err) {
			err.stack;
			if (w && !w.errored) w.errored = err;
			if (r && !r.errored) r.errored = err;
			if (sync) process.nextTick(emitErrorNT, stream, err);
			else emitErrorNT(stream, err);
		}
	}
	function construct(stream, cb) {
		if (typeof stream._construct !== "function") return;
		const r = stream._readableState;
		const w = stream._writableState;
		if (r) r.constructed = false;
		if (w) w.constructed = false;
		stream.once(kConstruct, cb);
		if (stream.listenerCount(kConstruct) > 1) return;
		process.nextTick(constructNT, stream);
	}
	function constructNT(stream) {
		let called = false;
		function onConstruct(err) {
			if (called) {
				errorOrDestroy(stream, err !== null && err !== void 0 ? err : new ERR_MULTIPLE_CALLBACK());
				return;
			}
			called = true;
			const r = stream._readableState;
			const w = stream._writableState;
			const s = w || r;
			if (r) r.constructed = true;
			if (w) w.constructed = true;
			if (s.destroyed) stream.emit(kDestroy, err);
			else if (err) errorOrDestroy(stream, err, true);
			else process.nextTick(emitConstructNT, stream);
		}
		try {
			stream._construct((err) => {
				process.nextTick(onConstruct, err);
			});
		} catch (err) {
			process.nextTick(onConstruct, err);
		}
	}
	function emitConstructNT(stream) {
		stream.emit(kConstruct);
	}
	function isRequest(stream) {
		return (stream === null || stream === void 0 ? void 0 : stream.setHeader) && typeof stream.abort === "function";
	}
	function emitCloseLegacy(stream) {
		stream.emit("close");
	}
	function emitErrorCloseLegacy(stream, err) {
		stream.emit("error", err);
		process.nextTick(emitCloseLegacy, stream);
	}
	function destroyer(stream, err) {
		if (!stream || isDestroyed(stream)) return;
		if (!err && !isFinished(stream)) err = new AbortError();
		if (isServerRequest(stream)) {
			stream.socket = null;
			stream.destroy(err);
		} else if (isRequest(stream)) stream.abort();
		else if (isRequest(stream.req)) stream.req.abort();
		else if (typeof stream.destroy === "function") stream.destroy(err);
		else if (typeof stream.close === "function") stream.close();
		else if (err) process.nextTick(emitErrorCloseLegacy, stream, err);
		else process.nextTick(emitCloseLegacy, stream);
		if (!stream.destroyed) stream[kIsDestroyed] = true;
	}
	module.exports = {
		construct,
		destroyer,
		destroy,
		undestroy,
		errorOrDestroy
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/legacy.js
var require_legacy = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { ArrayIsArray, ObjectSetPrototypeOf } = require_primordials();
	var { EventEmitter: EE } = (init_events(), __toCommonJS(events_exports));
	function Stream(opts) {
		EE.call(this, opts);
	}
	ObjectSetPrototypeOf(Stream.prototype, EE.prototype);
	ObjectSetPrototypeOf(Stream, EE);
	Stream.prototype.pipe = function(dest, options) {
		const source = this;
		function ondata(chunk) {
			if (dest.writable && dest.write(chunk) === false && source.pause) source.pause();
		}
		source.on("data", ondata);
		function ondrain() {
			if (source.readable && source.resume) source.resume();
		}
		dest.on("drain", ondrain);
		if (!dest._isStdio && (!options || options.end !== false)) {
			source.on("end", onend);
			source.on("close", onclose);
		}
		let didOnEnd = false;
		function onend() {
			if (didOnEnd) return;
			didOnEnd = true;
			dest.end();
		}
		function onclose() {
			if (didOnEnd) return;
			didOnEnd = true;
			if (typeof dest.destroy === "function") dest.destroy();
		}
		function onerror(er) {
			cleanup();
			if (EE.listenerCount(this, "error") === 0) this.emit("error", er);
		}
		prependListener(source, "error", onerror);
		prependListener(dest, "error", onerror);
		function cleanup() {
			source.removeListener("data", ondata);
			dest.removeListener("drain", ondrain);
			source.removeListener("end", onend);
			source.removeListener("close", onclose);
			source.removeListener("error", onerror);
			dest.removeListener("error", onerror);
			source.removeListener("end", cleanup);
			source.removeListener("close", cleanup);
			dest.removeListener("close", cleanup);
		}
		source.on("end", cleanup);
		source.on("close", cleanup);
		dest.on("close", cleanup);
		dest.emit("pipe", source);
		return dest;
	};
	function prependListener(emitter, event, fn) {
		if (typeof emitter.prependListener === "function") return emitter.prependListener(event, fn);
		if (!emitter._events || !emitter._events[event]) emitter.on(event, fn);
		else if (ArrayIsArray(emitter._events[event])) emitter._events[event].unshift(fn);
		else emitter._events[event] = [fn, emitter._events[event]];
	}
	module.exports = {
		Stream,
		prependListener
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/add-abort-signal.js
var require_add_abort_signal = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { SymbolDispose } = require_primordials();
	var { AbortError, codes } = require_errors();
	var { isNodeStream, isWebStream, kControllerErrorFunction } = require_utils();
	var eos = require_end_of_stream();
	var { ERR_INVALID_ARG_TYPE } = codes;
	var addAbortListener;
	var validateAbortSignal = (signal, name) => {
		if (typeof signal !== "object" || !("aborted" in signal)) throw new ERR_INVALID_ARG_TYPE(name, "AbortSignal", signal);
	};
	module.exports.addAbortSignal = function addAbortSignal(signal, stream) {
		validateAbortSignal(signal, "signal");
		if (!isNodeStream(stream) && !isWebStream(stream)) throw new ERR_INVALID_ARG_TYPE("stream", [
			"ReadableStream",
			"WritableStream",
			"Stream"
		], stream);
		return module.exports.addAbortSignalNoValidate(signal, stream);
	};
	module.exports.addAbortSignalNoValidate = function(signal, stream) {
		if (typeof signal !== "object" || !("aborted" in signal)) return stream;
		const onAbort = isNodeStream(stream) ? () => {
			stream.destroy(new AbortError(void 0, { cause: signal.reason }));
		} : () => {
			stream[kControllerErrorFunction](new AbortError(void 0, { cause: signal.reason }));
		};
		if (signal.aborted) onAbort();
		else {
			addAbortListener = addAbortListener || require_util().addAbortListener;
			eos(stream, addAbortListener(signal, onAbort)[SymbolDispose]);
		}
		return stream;
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/buffer_list.js
var require_buffer_list = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { StringPrototypeSlice, SymbolIterator, TypedArrayPrototypeSet, Uint8Array } = require_primordials();
	var { Buffer } = (init_buffer(), __toCommonJS(buffer_exports));
	var { inspect } = require_util();
	module.exports = class BufferList {
		constructor() {
			this.head = null;
			this.tail = null;
			this.length = 0;
		}
		push(v) {
			const entry = {
				data: v,
				next: null
			};
			if (this.length > 0) this.tail.next = entry;
			else this.head = entry;
			this.tail = entry;
			++this.length;
		}
		unshift(v) {
			const entry = {
				data: v,
				next: this.head
			};
			if (this.length === 0) this.tail = entry;
			this.head = entry;
			++this.length;
		}
		shift() {
			if (this.length === 0) return;
			const ret = this.head.data;
			if (this.length === 1) this.head = this.tail = null;
			else this.head = this.head.next;
			--this.length;
			return ret;
		}
		clear() {
			this.head = this.tail = null;
			this.length = 0;
		}
		join(s) {
			if (this.length === 0) return "";
			let p = this.head;
			let ret = "" + p.data;
			while ((p = p.next) !== null) ret += s + p.data;
			return ret;
		}
		concat(n) {
			if (this.length === 0) return Buffer.alloc(0);
			const ret = Buffer.allocUnsafe(n >>> 0);
			let p = this.head;
			let i = 0;
			while (p) {
				TypedArrayPrototypeSet(ret, p.data, i);
				i += p.data.length;
				p = p.next;
			}
			return ret;
		}
		consume(n, hasStrings) {
			const data = this.head.data;
			if (n < data.length) {
				const slice = data.slice(0, n);
				this.head.data = data.slice(n);
				return slice;
			}
			if (n === data.length) return this.shift();
			return hasStrings ? this._getString(n) : this._getBuffer(n);
		}
		first() {
			return this.head.data;
		}
		*[SymbolIterator]() {
			for (let p = this.head; p; p = p.next) yield p.data;
		}
		_getString(n) {
			let ret = "";
			let p = this.head;
			let c = 0;
			do {
				const str = p.data;
				if (n > str.length) {
					ret += str;
					n -= str.length;
				} else {
					if (n === str.length) {
						ret += str;
						++c;
						if (p.next) this.head = p.next;
						else this.head = this.tail = null;
					} else {
						ret += StringPrototypeSlice(str, 0, n);
						this.head = p;
						p.data = StringPrototypeSlice(str, n);
					}
					break;
				}
				++c;
			} while ((p = p.next) !== null);
			this.length -= c;
			return ret;
		}
		_getBuffer(n) {
			const ret = Buffer.allocUnsafe(n);
			const retLen = n;
			let p = this.head;
			let c = 0;
			do {
				const buf = p.data;
				if (n > buf.length) {
					TypedArrayPrototypeSet(ret, buf, retLen - n);
					n -= buf.length;
				} else {
					if (n === buf.length) {
						TypedArrayPrototypeSet(ret, buf, retLen - n);
						++c;
						if (p.next) this.head = p.next;
						else this.head = this.tail = null;
					} else {
						TypedArrayPrototypeSet(ret, new Uint8Array(buf.buffer, buf.byteOffset, n), retLen - n);
						this.head = p;
						p.data = buf.slice(n);
					}
					break;
				}
				++c;
			} while ((p = p.next) !== null);
			this.length -= c;
			return ret;
		}
		[Symbol.for("nodejs.util.inspect.custom")](_, options) {
			return inspect(this, {
				...options,
				depth: 0,
				customInspect: false
			});
		}
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/state.js
var require_state = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { MathFloor, NumberIsInteger } = require_primordials();
	var { validateInteger } = require_validators();
	var { ERR_INVALID_ARG_VALUE } = require_errors().codes;
	var defaultHighWaterMarkBytes = 16 * 1024;
	var defaultHighWaterMarkObjectMode = 16;
	function highWaterMarkFrom(options, isDuplex, duplexKey) {
		return options.highWaterMark != null ? options.highWaterMark : isDuplex ? options[duplexKey] : null;
	}
	function getDefaultHighWaterMark(objectMode) {
		return objectMode ? defaultHighWaterMarkObjectMode : defaultHighWaterMarkBytes;
	}
	function setDefaultHighWaterMark(objectMode, value) {
		validateInteger(value, "value", 0);
		if (objectMode) defaultHighWaterMarkObjectMode = value;
		else defaultHighWaterMarkBytes = value;
	}
	function getHighWaterMark(state, options, duplexKey, isDuplex) {
		const hwm = highWaterMarkFrom(options, isDuplex, duplexKey);
		if (hwm != null) {
			if (!NumberIsInteger(hwm) || hwm < 0) throw new ERR_INVALID_ARG_VALUE(isDuplex ? `options.${duplexKey}` : "options.highWaterMark", hwm);
			return MathFloor(hwm);
		}
		return getDefaultHighWaterMark(state.objectMode);
	}
	module.exports = {
		getHighWaterMark,
		getDefaultHighWaterMark,
		setDefaultHighWaterMark
	};
}));
//#endregion
//#region node_modules/safe-buffer/index.js
var require_safe_buffer = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	/*! safe-buffer. MIT License. Feross Aboukhadijeh <https://feross.org/opensource> */
	var buffer = (init_buffer(), __toCommonJS(buffer_exports));
	var Buffer = buffer.Buffer;
	function copyProps(src, dst) {
		for (var key in src) dst[key] = src[key];
	}
	if (Buffer.from && Buffer.alloc && Buffer.allocUnsafe && Buffer.allocUnsafeSlow) module.exports = buffer;
	else {
		copyProps(buffer, exports);
		exports.Buffer = SafeBuffer;
	}
	function SafeBuffer(arg, encodingOrOffset, length) {
		return Buffer(arg, encodingOrOffset, length);
	}
	SafeBuffer.prototype = Object.create(Buffer.prototype);
	copyProps(Buffer, SafeBuffer);
	SafeBuffer.from = function(arg, encodingOrOffset, length) {
		if (typeof arg === "number") throw new TypeError("Argument must not be a number");
		return Buffer(arg, encodingOrOffset, length);
	};
	SafeBuffer.alloc = function(size, fill, encoding) {
		if (typeof size !== "number") throw new TypeError("Argument must be a number");
		var buf = Buffer(size);
		if (fill !== void 0) if (typeof encoding === "string") buf.fill(fill, encoding);
		else buf.fill(fill);
		else buf.fill(0);
		return buf;
	};
	SafeBuffer.allocUnsafe = function(size) {
		if (typeof size !== "number") throw new TypeError("Argument must be a number");
		return Buffer(size);
	};
	SafeBuffer.allocUnsafeSlow = function(size) {
		if (typeof size !== "number") throw new TypeError("Argument must be a number");
		return buffer.SlowBuffer(size);
	};
}));
//#endregion
//#region node_modules/string_decoder/lib/string_decoder.js
var require_string_decoder = /* @__PURE__ */ __commonJSMin(((exports) => {
	var Buffer = require_safe_buffer().Buffer;
	var isEncoding = Buffer.isEncoding || function(encoding) {
		encoding = "" + encoding;
		switch (encoding && encoding.toLowerCase()) {
			case "hex":
			case "utf8":
			case "utf-8":
			case "ascii":
			case "binary":
			case "base64":
			case "ucs2":
			case "ucs-2":
			case "utf16le":
			case "utf-16le":
			case "raw": return true;
			default: return false;
		}
	};
	function _normalizeEncoding(enc) {
		if (!enc) return "utf8";
		var retried;
		while (true) switch (enc) {
			case "utf8":
			case "utf-8": return "utf8";
			case "ucs2":
			case "ucs-2":
			case "utf16le":
			case "utf-16le": return "utf16le";
			case "latin1":
			case "binary": return "latin1";
			case "base64":
			case "ascii":
			case "hex": return enc;
			default:
				if (retried) return;
				enc = ("" + enc).toLowerCase();
				retried = true;
		}
	}
	function normalizeEncoding(enc) {
		var nenc = _normalizeEncoding(enc);
		if (typeof nenc !== "string" && (Buffer.isEncoding === isEncoding || !isEncoding(enc))) throw new Error("Unknown encoding: " + enc);
		return nenc || enc;
	}
	exports.StringDecoder = StringDecoder;
	function StringDecoder(encoding) {
		this.encoding = normalizeEncoding(encoding);
		var nb;
		switch (this.encoding) {
			case "utf16le":
				this.text = utf16Text;
				this.end = utf16End;
				nb = 4;
				break;
			case "utf8":
				this.fillLast = utf8FillLast;
				nb = 4;
				break;
			case "base64":
				this.text = base64Text;
				this.end = base64End;
				nb = 3;
				break;
			default:
				this.write = simpleWrite;
				this.end = simpleEnd;
				return;
		}
		this.lastNeed = 0;
		this.lastTotal = 0;
		this.lastChar = Buffer.allocUnsafe(nb);
	}
	StringDecoder.prototype.write = function(buf) {
		if (buf.length === 0) return "";
		var r;
		var i;
		if (this.lastNeed) {
			r = this.fillLast(buf);
			if (r === void 0) return "";
			i = this.lastNeed;
			this.lastNeed = 0;
		} else i = 0;
		if (i < buf.length) return r ? r + this.text(buf, i) : this.text(buf, i);
		return r || "";
	};
	StringDecoder.prototype.end = utf8End;
	StringDecoder.prototype.text = utf8Text;
	StringDecoder.prototype.fillLast = function(buf) {
		if (this.lastNeed <= buf.length) {
			buf.copy(this.lastChar, this.lastTotal - this.lastNeed, 0, this.lastNeed);
			return this.lastChar.toString(this.encoding, 0, this.lastTotal);
		}
		buf.copy(this.lastChar, this.lastTotal - this.lastNeed, 0, buf.length);
		this.lastNeed -= buf.length;
	};
	function utf8CheckByte(byte) {
		if (byte <= 127) return 0;
		else if (byte >> 5 === 6) return 2;
		else if (byte >> 4 === 14) return 3;
		else if (byte >> 3 === 30) return 4;
		return byte >> 6 === 2 ? -1 : -2;
	}
	function utf8CheckIncomplete(self, buf, i) {
		var j = buf.length - 1;
		if (j < i) return 0;
		var nb = utf8CheckByte(buf[j]);
		if (nb >= 0) {
			if (nb > 0) self.lastNeed = nb - 1;
			return nb;
		}
		if (--j < i || nb === -2) return 0;
		nb = utf8CheckByte(buf[j]);
		if (nb >= 0) {
			if (nb > 0) self.lastNeed = nb - 2;
			return nb;
		}
		if (--j < i || nb === -2) return 0;
		nb = utf8CheckByte(buf[j]);
		if (nb >= 0) {
			if (nb > 0) if (nb === 2) nb = 0;
			else self.lastNeed = nb - 3;
			return nb;
		}
		return 0;
	}
	function utf8CheckExtraBytes(self, buf, p) {
		if ((buf[0] & 192) !== 128) {
			self.lastNeed = 0;
			return "�";
		}
		if (self.lastNeed > 1 && buf.length > 1) {
			if ((buf[1] & 192) !== 128) {
				self.lastNeed = 1;
				return "�";
			}
			if (self.lastNeed > 2 && buf.length > 2) {
				if ((buf[2] & 192) !== 128) {
					self.lastNeed = 2;
					return "�";
				}
			}
		}
	}
	function utf8FillLast(buf) {
		var p = this.lastTotal - this.lastNeed;
		var r = utf8CheckExtraBytes(this, buf, p);
		if (r !== void 0) return r;
		if (this.lastNeed <= buf.length) {
			buf.copy(this.lastChar, p, 0, this.lastNeed);
			return this.lastChar.toString(this.encoding, 0, this.lastTotal);
		}
		buf.copy(this.lastChar, p, 0, buf.length);
		this.lastNeed -= buf.length;
	}
	function utf8Text(buf, i) {
		var total = utf8CheckIncomplete(this, buf, i);
		if (!this.lastNeed) return buf.toString("utf8", i);
		this.lastTotal = total;
		var end = buf.length - (total - this.lastNeed);
		buf.copy(this.lastChar, 0, end);
		return buf.toString("utf8", i, end);
	}
	function utf8End(buf) {
		var r = buf && buf.length ? this.write(buf) : "";
		if (this.lastNeed) return r + "�";
		return r;
	}
	function utf16Text(buf, i) {
		if ((buf.length - i) % 2 === 0) {
			var r = buf.toString("utf16le", i);
			if (r) {
				var c = r.charCodeAt(r.length - 1);
				if (c >= 55296 && c <= 56319) {
					this.lastNeed = 2;
					this.lastTotal = 4;
					this.lastChar[0] = buf[buf.length - 2];
					this.lastChar[1] = buf[buf.length - 1];
					return r.slice(0, -1);
				}
			}
			return r;
		}
		this.lastNeed = 1;
		this.lastTotal = 2;
		this.lastChar[0] = buf[buf.length - 1];
		return buf.toString("utf16le", i, buf.length - 1);
	}
	function utf16End(buf) {
		var r = buf && buf.length ? this.write(buf) : "";
		if (this.lastNeed) {
			var end = this.lastTotal - this.lastNeed;
			return r + this.lastChar.toString("utf16le", 0, end);
		}
		return r;
	}
	function base64Text(buf, i) {
		var n = (buf.length - i) % 3;
		if (n === 0) return buf.toString("base64", i);
		this.lastNeed = 3 - n;
		this.lastTotal = 3;
		if (n === 1) this.lastChar[0] = buf[buf.length - 1];
		else {
			this.lastChar[0] = buf[buf.length - 2];
			this.lastChar[1] = buf[buf.length - 1];
		}
		return buf.toString("base64", i, buf.length - n);
	}
	function base64End(buf) {
		var r = buf && buf.length ? this.write(buf) : "";
		if (this.lastNeed) return r + this.lastChar.toString("base64", 0, 3 - this.lastNeed);
		return r;
	}
	function simpleWrite(buf) {
		return buf.toString(this.encoding);
	}
	function simpleEnd(buf) {
		return buf && buf.length ? this.write(buf) : "";
	}
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/from.js
var require_from = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var { PromisePrototypeThen, SymbolAsyncIterator, SymbolIterator } = require_primordials();
	var { Buffer } = (init_buffer(), __toCommonJS(buffer_exports));
	var { ERR_INVALID_ARG_TYPE, ERR_STREAM_NULL_VALUES } = require_errors().codes;
	function from(Readable, iterable, opts) {
		let iterator;
		if (typeof iterable === "string" || iterable instanceof Buffer) return new Readable({
			objectMode: true,
			...opts,
			read() {
				this.push(iterable);
				this.push(null);
			}
		});
		let isAsync;
		if (iterable && iterable[SymbolAsyncIterator]) {
			isAsync = true;
			iterator = iterable[SymbolAsyncIterator]();
		} else if (iterable && iterable[SymbolIterator]) {
			isAsync = false;
			iterator = iterable[SymbolIterator]();
		} else throw new ERR_INVALID_ARG_TYPE("iterable", ["Iterable"], iterable);
		const readable = new Readable({
			objectMode: true,
			highWaterMark: 1,
			...opts
		});
		let reading = false;
		readable._read = function() {
			if (!reading) {
				reading = true;
				next();
			}
		};
		readable._destroy = function(error, cb) {
			PromisePrototypeThen(close(error), () => process.nextTick(cb, error), (e) => process.nextTick(cb, e || error));
		};
		async function close(error) {
			const hadError = error !== void 0 && error !== null;
			const hasThrow = typeof iterator.throw === "function";
			if (hadError && hasThrow) {
				const { value, done } = await iterator.throw(error);
				await value;
				if (done) return;
			}
			if (typeof iterator.return === "function") {
				const { value } = await iterator.return();
				await value;
			}
		}
		async function next() {
			for (;;) {
				try {
					const { value, done } = isAsync ? await iterator.next() : iterator.next();
					if (done) readable.push(null);
					else {
						const res = value && typeof value.then === "function" ? await value : value;
						if (res === null) {
							reading = false;
							throw new ERR_STREAM_NULL_VALUES();
						} else if (readable.push(res)) continue;
						else reading = false;
					}
				} catch (err) {
					readable.destroy(err);
				}
				break;
			}
		}
		return readable;
	}
	module.exports = from;
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/readable.js
var require_readable = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var { ArrayPrototypeIndexOf, NumberIsInteger, NumberIsNaN, NumberParseInt, ObjectDefineProperties, ObjectKeys, ObjectSetPrototypeOf, Promise, SafeSet, SymbolAsyncDispose, SymbolAsyncIterator, Symbol } = require_primordials();
	module.exports = Readable;
	Readable.ReadableState = ReadableState;
	var { EventEmitter: EE } = (init_events(), __toCommonJS(events_exports));
	var { Stream, prependListener } = require_legacy();
	var { Buffer } = (init_buffer(), __toCommonJS(buffer_exports));
	var { addAbortSignal } = require_add_abort_signal();
	var eos = require_end_of_stream();
	var debug = require_util().debuglog("stream", (fn) => {
		debug = fn;
	});
	var BufferList = require_buffer_list();
	var destroyImpl = require_destroy();
	var { getHighWaterMark, getDefaultHighWaterMark } = require_state();
	var { aggregateTwoErrors, codes: { ERR_INVALID_ARG_TYPE, ERR_METHOD_NOT_IMPLEMENTED, ERR_OUT_OF_RANGE, ERR_STREAM_PUSH_AFTER_EOF, ERR_STREAM_UNSHIFT_AFTER_END_EVENT }, AbortError } = require_errors();
	var { validateObject } = require_validators();
	var kPaused = Symbol("kPaused");
	var { StringDecoder } = require_string_decoder();
	var from = require_from();
	ObjectSetPrototypeOf(Readable.prototype, Stream.prototype);
	ObjectSetPrototypeOf(Readable, Stream);
	var nop = () => {};
	var { errorOrDestroy } = destroyImpl;
	var kObjectMode = 1;
	var kEnded = 2;
	var kEndEmitted = 4;
	var kReading = 8;
	var kConstructed = 16;
	var kSync = 32;
	var kNeedReadable = 64;
	var kEmittedReadable = 128;
	var kReadableListening = 256;
	var kResumeScheduled = 512;
	var kErrorEmitted = 1024;
	var kEmitClose = 2048;
	var kAutoDestroy = 4096;
	var kDestroyed = 8192;
	var kClosed = 16384;
	var kCloseEmitted = 32768;
	var kMultiAwaitDrain = 65536;
	var kReadingMore = 1 << 17;
	var kDataEmitted = 1 << 18;
	function makeBitMapDescriptor(bit) {
		return {
			enumerable: false,
			get() {
				return (this.state & bit) !== 0;
			},
			set(value) {
				if (value) this.state |= bit;
				else this.state &= ~bit;
			}
		};
	}
	ObjectDefineProperties(ReadableState.prototype, {
		objectMode: makeBitMapDescriptor(kObjectMode),
		ended: makeBitMapDescriptor(kEnded),
		endEmitted: makeBitMapDescriptor(kEndEmitted),
		reading: makeBitMapDescriptor(kReading),
		constructed: makeBitMapDescriptor(kConstructed),
		sync: makeBitMapDescriptor(kSync),
		needReadable: makeBitMapDescriptor(kNeedReadable),
		emittedReadable: makeBitMapDescriptor(kEmittedReadable),
		readableListening: makeBitMapDescriptor(kReadableListening),
		resumeScheduled: makeBitMapDescriptor(kResumeScheduled),
		errorEmitted: makeBitMapDescriptor(kErrorEmitted),
		emitClose: makeBitMapDescriptor(kEmitClose),
		autoDestroy: makeBitMapDescriptor(kAutoDestroy),
		destroyed: makeBitMapDescriptor(kDestroyed),
		closed: makeBitMapDescriptor(kClosed),
		closeEmitted: makeBitMapDescriptor(kCloseEmitted),
		multiAwaitDrain: makeBitMapDescriptor(kMultiAwaitDrain),
		readingMore: makeBitMapDescriptor(kReadingMore),
		dataEmitted: makeBitMapDescriptor(kDataEmitted)
	});
	function ReadableState(options, stream, isDuplex) {
		if (typeof isDuplex !== "boolean") isDuplex = stream instanceof require_duplex();
		this.state = 6192;
		if (options && options.objectMode) this.state |= kObjectMode;
		if (isDuplex && options && options.readableObjectMode) this.state |= kObjectMode;
		this.highWaterMark = options ? getHighWaterMark(this, options, "readableHighWaterMark", isDuplex) : getDefaultHighWaterMark(false);
		this.buffer = new BufferList();
		this.length = 0;
		this.pipes = [];
		this.flowing = null;
		this[kPaused] = null;
		if (options && options.emitClose === false) this.state &= -2049;
		if (options && options.autoDestroy === false) this.state &= -4097;
		this.errored = null;
		this.defaultEncoding = options && options.defaultEncoding || "utf8";
		this.awaitDrainWriters = null;
		this.decoder = null;
		this.encoding = null;
		if (options && options.encoding) {
			this.decoder = new StringDecoder(options.encoding);
			this.encoding = options.encoding;
		}
	}
	function Readable(options) {
		if (!(this instanceof Readable)) return new Readable(options);
		const isDuplex = this instanceof require_duplex();
		this._readableState = new ReadableState(options, this, isDuplex);
		if (options) {
			if (typeof options.read === "function") this._read = options.read;
			if (typeof options.destroy === "function") this._destroy = options.destroy;
			if (typeof options.construct === "function") this._construct = options.construct;
			if (options.signal && !isDuplex) addAbortSignal(options.signal, this);
		}
		Stream.call(this, options);
		destroyImpl.construct(this, () => {
			if (this._readableState.needReadable) maybeReadMore(this, this._readableState);
		});
	}
	Readable.prototype.destroy = destroyImpl.destroy;
	Readable.prototype._undestroy = destroyImpl.undestroy;
	Readable.prototype._destroy = function(err, cb) {
		cb(err);
	};
	Readable.prototype[EE.captureRejectionSymbol] = function(err) {
		this.destroy(err);
	};
	Readable.prototype[SymbolAsyncDispose] = function() {
		let error;
		if (!this.destroyed) {
			error = this.readableEnded ? null : new AbortError();
			this.destroy(error);
		}
		return new Promise((resolve, reject) => eos(this, (err) => err && err !== error ? reject(err) : resolve(null)));
	};
	Readable.prototype.push = function(chunk, encoding) {
		return readableAddChunk(this, chunk, encoding, false);
	};
	Readable.prototype.unshift = function(chunk, encoding) {
		return readableAddChunk(this, chunk, encoding, true);
	};
	function readableAddChunk(stream, chunk, encoding, addToFront) {
		debug("readableAddChunk", chunk);
		const state = stream._readableState;
		let err;
		if ((state.state & kObjectMode) === 0) {
			if (typeof chunk === "string") {
				encoding = encoding || state.defaultEncoding;
				if (state.encoding !== encoding) if (addToFront && state.encoding) chunk = Buffer.from(chunk, encoding).toString(state.encoding);
				else {
					chunk = Buffer.from(chunk, encoding);
					encoding = "";
				}
			} else if (chunk instanceof Buffer) encoding = "";
			else if (Stream._isUint8Array(chunk)) {
				chunk = Stream._uint8ArrayToBuffer(chunk);
				encoding = "";
			} else if (chunk != null) err = new ERR_INVALID_ARG_TYPE("chunk", [
				"string",
				"Buffer",
				"Uint8Array"
			], chunk);
		}
		if (err) errorOrDestroy(stream, err);
		else if (chunk === null) {
			state.state &= -9;
			onEofChunk(stream, state);
		} else if ((state.state & kObjectMode) !== 0 || chunk && chunk.length > 0) if (addToFront) if ((state.state & kEndEmitted) !== 0) errorOrDestroy(stream, new ERR_STREAM_UNSHIFT_AFTER_END_EVENT());
		else if (state.destroyed || state.errored) return false;
		else addChunk(stream, state, chunk, true);
		else if (state.ended) errorOrDestroy(stream, new ERR_STREAM_PUSH_AFTER_EOF());
		else if (state.destroyed || state.errored) return false;
		else {
			state.state &= -9;
			if (state.decoder && !encoding) {
				chunk = state.decoder.write(chunk);
				if (state.objectMode || chunk.length !== 0) addChunk(stream, state, chunk, false);
				else maybeReadMore(stream, state);
			} else addChunk(stream, state, chunk, false);
		}
		else if (!addToFront) {
			state.state &= -9;
			maybeReadMore(stream, state);
		}
		return !state.ended && (state.length < state.highWaterMark || state.length === 0);
	}
	function addChunk(stream, state, chunk, addToFront) {
		if (state.flowing && state.length === 0 && !state.sync && stream.listenerCount("data") > 0) {
			if ((state.state & kMultiAwaitDrain) !== 0) state.awaitDrainWriters.clear();
			else state.awaitDrainWriters = null;
			state.dataEmitted = true;
			stream.emit("data", chunk);
		} else {
			state.length += state.objectMode ? 1 : chunk.length;
			if (addToFront) state.buffer.unshift(chunk);
			else state.buffer.push(chunk);
			if ((state.state & kNeedReadable) !== 0) emitReadable(stream);
		}
		maybeReadMore(stream, state);
	}
	Readable.prototype.isPaused = function() {
		const state = this._readableState;
		return state[kPaused] === true || state.flowing === false;
	};
	Readable.prototype.setEncoding = function(enc) {
		const decoder = new StringDecoder(enc);
		this._readableState.decoder = decoder;
		this._readableState.encoding = this._readableState.decoder.encoding;
		const buffer = this._readableState.buffer;
		let content = "";
		for (const data of buffer) content += decoder.write(data);
		buffer.clear();
		if (content !== "") buffer.push(content);
		this._readableState.length = content.length;
		return this;
	};
	var MAX_HWM = 1073741824;
	function computeNewHighWaterMark(n) {
		if (n > MAX_HWM) throw new ERR_OUT_OF_RANGE("size", "<= 1GiB", n);
		else {
			n--;
			n |= n >>> 1;
			n |= n >>> 2;
			n |= n >>> 4;
			n |= n >>> 8;
			n |= n >>> 16;
			n++;
		}
		return n;
	}
	function howMuchToRead(n, state) {
		if (n <= 0 || state.length === 0 && state.ended) return 0;
		if ((state.state & kObjectMode) !== 0) return 1;
		if (NumberIsNaN(n)) {
			if (state.flowing && state.length) return state.buffer.first().length;
			return state.length;
		}
		if (n <= state.length) return n;
		return state.ended ? state.length : 0;
	}
	Readable.prototype.read = function(n) {
		debug("read", n);
		if (n === void 0) n = NaN;
		else if (!NumberIsInteger(n)) n = NumberParseInt(n, 10);
		const state = this._readableState;
		const nOrig = n;
		if (n > state.highWaterMark) state.highWaterMark = computeNewHighWaterMark(n);
		if (n !== 0) state.state &= -129;
		if (n === 0 && state.needReadable && ((state.highWaterMark !== 0 ? state.length >= state.highWaterMark : state.length > 0) || state.ended)) {
			debug("read: emitReadable", state.length, state.ended);
			if (state.length === 0 && state.ended) endReadable(this);
			else emitReadable(this);
			return null;
		}
		n = howMuchToRead(n, state);
		if (n === 0 && state.ended) {
			if (state.length === 0) endReadable(this);
			return null;
		}
		let doRead = (state.state & kNeedReadable) !== 0;
		debug("need readable", doRead);
		if (state.length === 0 || state.length - n < state.highWaterMark) {
			doRead = true;
			debug("length less than watermark", doRead);
		}
		if (state.ended || state.reading || state.destroyed || state.errored || !state.constructed) {
			doRead = false;
			debug("reading, ended or constructing", doRead);
		} else if (doRead) {
			debug("do read");
			state.state |= 40;
			if (state.length === 0) state.state |= kNeedReadable;
			try {
				this._read(state.highWaterMark);
			} catch (err) {
				errorOrDestroy(this, err);
			}
			state.state &= -33;
			if (!state.reading) n = howMuchToRead(nOrig, state);
		}
		let ret;
		if (n > 0) ret = fromList(n, state);
		else ret = null;
		if (ret === null) {
			state.needReadable = state.length <= state.highWaterMark;
			n = 0;
		} else {
			state.length -= n;
			if (state.multiAwaitDrain) state.awaitDrainWriters.clear();
			else state.awaitDrainWriters = null;
		}
		if (state.length === 0) {
			if (!state.ended) state.needReadable = true;
			if (nOrig !== n && state.ended) endReadable(this);
		}
		if (ret !== null && !state.errorEmitted && !state.closeEmitted) {
			state.dataEmitted = true;
			this.emit("data", ret);
		}
		return ret;
	};
	function onEofChunk(stream, state) {
		debug("onEofChunk");
		if (state.ended) return;
		if (state.decoder) {
			const chunk = state.decoder.end();
			if (chunk && chunk.length) {
				state.buffer.push(chunk);
				state.length += state.objectMode ? 1 : chunk.length;
			}
		}
		state.ended = true;
		if (state.sync) emitReadable(stream);
		else {
			state.needReadable = false;
			state.emittedReadable = true;
			emitReadable_(stream);
		}
	}
	function emitReadable(stream) {
		const state = stream._readableState;
		debug("emitReadable", state.needReadable, state.emittedReadable);
		state.needReadable = false;
		if (!state.emittedReadable) {
			debug("emitReadable", state.flowing);
			state.emittedReadable = true;
			process.nextTick(emitReadable_, stream);
		}
	}
	function emitReadable_(stream) {
		const state = stream._readableState;
		debug("emitReadable_", state.destroyed, state.length, state.ended);
		if (!state.destroyed && !state.errored && (state.length || state.ended)) {
			stream.emit("readable");
			state.emittedReadable = false;
		}
		state.needReadable = !state.flowing && !state.ended && state.length <= state.highWaterMark;
		flow(stream);
	}
	function maybeReadMore(stream, state) {
		if (!state.readingMore && state.constructed) {
			state.readingMore = true;
			process.nextTick(maybeReadMore_, stream, state);
		}
	}
	function maybeReadMore_(stream, state) {
		while (!state.reading && !state.ended && (state.length < state.highWaterMark || state.flowing && state.length === 0)) {
			const len = state.length;
			debug("maybeReadMore read 0");
			stream.read(0);
			if (len === state.length) break;
		}
		state.readingMore = false;
	}
	Readable.prototype._read = function(n) {
		throw new ERR_METHOD_NOT_IMPLEMENTED("_read()");
	};
	Readable.prototype.pipe = function(dest, pipeOpts) {
		const src = this;
		const state = this._readableState;
		if (state.pipes.length === 1) {
			if (!state.multiAwaitDrain) {
				state.multiAwaitDrain = true;
				state.awaitDrainWriters = new SafeSet(state.awaitDrainWriters ? [state.awaitDrainWriters] : []);
			}
		}
		state.pipes.push(dest);
		debug("pipe count=%d opts=%j", state.pipes.length, pipeOpts);
		const endFn = (!pipeOpts || pipeOpts.end !== false) && dest !== process.stdout && dest !== process.stderr ? onend : unpipe;
		if (state.endEmitted) process.nextTick(endFn);
		else src.once("end", endFn);
		dest.on("unpipe", onunpipe);
		function onunpipe(readable, unpipeInfo) {
			debug("onunpipe");
			if (readable === src) {
				if (unpipeInfo && unpipeInfo.hasUnpiped === false) {
					unpipeInfo.hasUnpiped = true;
					cleanup();
				}
			}
		}
		function onend() {
			debug("onend");
			dest.end();
		}
		let ondrain;
		let cleanedUp = false;
		function cleanup() {
			debug("cleanup");
			dest.removeListener("close", onclose);
			dest.removeListener("finish", onfinish);
			if (ondrain) dest.removeListener("drain", ondrain);
			dest.removeListener("error", onerror);
			dest.removeListener("unpipe", onunpipe);
			src.removeListener("end", onend);
			src.removeListener("end", unpipe);
			src.removeListener("data", ondata);
			cleanedUp = true;
			if (ondrain && state.awaitDrainWriters && (!dest._writableState || dest._writableState.needDrain)) ondrain();
		}
		function pause() {
			if (!cleanedUp) {
				if (state.pipes.length === 1 && state.pipes[0] === dest) {
					debug("false write response, pause", 0);
					state.awaitDrainWriters = dest;
					state.multiAwaitDrain = false;
				} else if (state.pipes.length > 1 && state.pipes.includes(dest)) {
					debug("false write response, pause", state.awaitDrainWriters.size);
					state.awaitDrainWriters.add(dest);
				}
				src.pause();
			}
			if (!ondrain) {
				ondrain = pipeOnDrain(src, dest);
				dest.on("drain", ondrain);
			}
		}
		src.on("data", ondata);
		function ondata(chunk) {
			debug("ondata");
			const ret = dest.write(chunk);
			debug("dest.write", ret);
			if (ret === false) pause();
		}
		function onerror(er) {
			debug("onerror", er);
			unpipe();
			dest.removeListener("error", onerror);
			if (dest.listenerCount("error") === 0) {
				const s = dest._writableState || dest._readableState;
				if (s && !s.errorEmitted) errorOrDestroy(dest, er);
				else dest.emit("error", er);
			}
		}
		prependListener(dest, "error", onerror);
		function onclose() {
			dest.removeListener("finish", onfinish);
			unpipe();
		}
		dest.once("close", onclose);
		function onfinish() {
			debug("onfinish");
			dest.removeListener("close", onclose);
			unpipe();
		}
		dest.once("finish", onfinish);
		function unpipe() {
			debug("unpipe");
			src.unpipe(dest);
		}
		dest.emit("pipe", src);
		if (dest.writableNeedDrain === true) pause();
		else if (!state.flowing) {
			debug("pipe resume");
			src.resume();
		}
		return dest;
	};
	function pipeOnDrain(src, dest) {
		return function pipeOnDrainFunctionResult() {
			const state = src._readableState;
			if (state.awaitDrainWriters === dest) {
				debug("pipeOnDrain", 1);
				state.awaitDrainWriters = null;
			} else if (state.multiAwaitDrain) {
				debug("pipeOnDrain", state.awaitDrainWriters.size);
				state.awaitDrainWriters.delete(dest);
			}
			if ((!state.awaitDrainWriters || state.awaitDrainWriters.size === 0) && src.listenerCount("data")) src.resume();
		};
	}
	Readable.prototype.unpipe = function(dest) {
		const state = this._readableState;
		const unpipeInfo = { hasUnpiped: false };
		if (state.pipes.length === 0) return this;
		if (!dest) {
			const dests = state.pipes;
			state.pipes = [];
			this.pause();
			for (let i = 0; i < dests.length; i++) dests[i].emit("unpipe", this, { hasUnpiped: false });
			return this;
		}
		const index = ArrayPrototypeIndexOf(state.pipes, dest);
		if (index === -1) return this;
		state.pipes.splice(index, 1);
		if (state.pipes.length === 0) this.pause();
		dest.emit("unpipe", this, unpipeInfo);
		return this;
	};
	Readable.prototype.on = function(ev, fn) {
		const res = Stream.prototype.on.call(this, ev, fn);
		const state = this._readableState;
		if (ev === "data") {
			state.readableListening = this.listenerCount("readable") > 0;
			if (state.flowing !== false) this.resume();
		} else if (ev === "readable") {
			if (!state.endEmitted && !state.readableListening) {
				state.readableListening = state.needReadable = true;
				state.flowing = false;
				state.emittedReadable = false;
				debug("on readable", state.length, state.reading);
				if (state.length) emitReadable(this);
				else if (!state.reading) process.nextTick(nReadingNextTick, this);
			}
		}
		return res;
	};
	Readable.prototype.addListener = Readable.prototype.on;
	Readable.prototype.removeListener = function(ev, fn) {
		const res = Stream.prototype.removeListener.call(this, ev, fn);
		if (ev === "readable") process.nextTick(updateReadableListening, this);
		return res;
	};
	Readable.prototype.off = Readable.prototype.removeListener;
	Readable.prototype.removeAllListeners = function(ev) {
		const res = Stream.prototype.removeAllListeners.apply(this, arguments);
		if (ev === "readable" || ev === void 0) process.nextTick(updateReadableListening, this);
		return res;
	};
	function updateReadableListening(self) {
		const state = self._readableState;
		state.readableListening = self.listenerCount("readable") > 0;
		if (state.resumeScheduled && state[kPaused] === false) state.flowing = true;
		else if (self.listenerCount("data") > 0) self.resume();
		else if (!state.readableListening) state.flowing = null;
	}
	function nReadingNextTick(self) {
		debug("readable nexttick read 0");
		self.read(0);
	}
	Readable.prototype.resume = function() {
		const state = this._readableState;
		if (!state.flowing) {
			debug("resume");
			state.flowing = !state.readableListening;
			resume(this, state);
		}
		state[kPaused] = false;
		return this;
	};
	function resume(stream, state) {
		if (!state.resumeScheduled) {
			state.resumeScheduled = true;
			process.nextTick(resume_, stream, state);
		}
	}
	function resume_(stream, state) {
		debug("resume", state.reading);
		if (!state.reading) stream.read(0);
		state.resumeScheduled = false;
		stream.emit("resume");
		flow(stream);
		if (state.flowing && !state.reading) stream.read(0);
	}
	Readable.prototype.pause = function() {
		debug("call pause flowing=%j", this._readableState.flowing);
		if (this._readableState.flowing !== false) {
			debug("pause");
			this._readableState.flowing = false;
			this.emit("pause");
		}
		this._readableState[kPaused] = true;
		return this;
	};
	function flow(stream) {
		const state = stream._readableState;
		debug("flow", state.flowing);
		while (state.flowing && stream.read() !== null);
	}
	Readable.prototype.wrap = function(stream) {
		let paused = false;
		stream.on("data", (chunk) => {
			if (!this.push(chunk) && stream.pause) {
				paused = true;
				stream.pause();
			}
		});
		stream.on("end", () => {
			this.push(null);
		});
		stream.on("error", (err) => {
			errorOrDestroy(this, err);
		});
		stream.on("close", () => {
			this.destroy();
		});
		stream.on("destroy", () => {
			this.destroy();
		});
		this._read = () => {
			if (paused && stream.resume) {
				paused = false;
				stream.resume();
			}
		};
		const streamKeys = ObjectKeys(stream);
		for (let j = 1; j < streamKeys.length; j++) {
			const i = streamKeys[j];
			if (this[i] === void 0 && typeof stream[i] === "function") this[i] = stream[i].bind(stream);
		}
		return this;
	};
	Readable.prototype[SymbolAsyncIterator] = function() {
		return streamToAsyncIterator(this);
	};
	Readable.prototype.iterator = function(options) {
		if (options !== void 0) validateObject(options, "options");
		return streamToAsyncIterator(this, options);
	};
	function streamToAsyncIterator(stream, options) {
		if (typeof stream.read !== "function") stream = Readable.wrap(stream, { objectMode: true });
		const iter = createAsyncIterator(stream, options);
		iter.stream = stream;
		return iter;
	}
	async function* createAsyncIterator(stream, options) {
		let callback = nop;
		function next(resolve) {
			if (this === stream) {
				callback();
				callback = nop;
			} else callback = resolve;
		}
		stream.on("readable", next);
		let error;
		const cleanup = eos(stream, { writable: false }, (err) => {
			error = err ? aggregateTwoErrors(error, err) : null;
			callback();
			callback = nop;
		});
		try {
			while (true) {
				const chunk = stream.destroyed ? null : stream.read();
				if (chunk !== null) yield chunk;
				else if (error) throw error;
				else if (error === null) return;
				else await new Promise(next);
			}
		} catch (err) {
			error = aggregateTwoErrors(error, err);
			throw error;
		} finally {
			if ((error || (options === null || options === void 0 ? void 0 : options.destroyOnReturn) !== false) && (error === void 0 || stream._readableState.autoDestroy)) destroyImpl.destroyer(stream, null);
			else {
				stream.off("readable", next);
				cleanup();
			}
		}
	}
	ObjectDefineProperties(Readable.prototype, {
		readable: {
			__proto__: null,
			get() {
				const r = this._readableState;
				return !!r && r.readable !== false && !r.destroyed && !r.errorEmitted && !r.endEmitted;
			},
			set(val) {
				if (this._readableState) this._readableState.readable = !!val;
			}
		},
		readableDidRead: {
			__proto__: null,
			enumerable: false,
			get: function() {
				return this._readableState.dataEmitted;
			}
		},
		readableAborted: {
			__proto__: null,
			enumerable: false,
			get: function() {
				return !!(this._readableState.readable !== false && (this._readableState.destroyed || this._readableState.errored) && !this._readableState.endEmitted);
			}
		},
		readableHighWaterMark: {
			__proto__: null,
			enumerable: false,
			get: function() {
				return this._readableState.highWaterMark;
			}
		},
		readableBuffer: {
			__proto__: null,
			enumerable: false,
			get: function() {
				return this._readableState && this._readableState.buffer;
			}
		},
		readableFlowing: {
			__proto__: null,
			enumerable: false,
			get: function() {
				return this._readableState.flowing;
			},
			set: function(state) {
				if (this._readableState) this._readableState.flowing = state;
			}
		},
		readableLength: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._readableState.length;
			}
		},
		readableObjectMode: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._readableState ? this._readableState.objectMode : false;
			}
		},
		readableEncoding: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._readableState ? this._readableState.encoding : null;
			}
		},
		errored: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._readableState ? this._readableState.errored : null;
			}
		},
		closed: {
			__proto__: null,
			get() {
				return this._readableState ? this._readableState.closed : false;
			}
		},
		destroyed: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._readableState ? this._readableState.destroyed : false;
			},
			set(value) {
				if (!this._readableState) return;
				this._readableState.destroyed = value;
			}
		},
		readableEnded: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._readableState ? this._readableState.endEmitted : false;
			}
		}
	});
	ObjectDefineProperties(ReadableState.prototype, {
		pipesCount: {
			__proto__: null,
			get() {
				return this.pipes.length;
			}
		},
		paused: {
			__proto__: null,
			get() {
				return this[kPaused] !== false;
			},
			set(value) {
				this[kPaused] = !!value;
			}
		}
	});
	Readable._fromList = fromList;
	function fromList(n, state) {
		if (state.length === 0) return null;
		let ret;
		if (state.objectMode) ret = state.buffer.shift();
		else if (!n || n >= state.length) {
			if (state.decoder) ret = state.buffer.join("");
			else if (state.buffer.length === 1) ret = state.buffer.first();
			else ret = state.buffer.concat(state.length);
			state.buffer.clear();
		} else ret = state.buffer.consume(n, state.decoder);
		return ret;
	}
	function endReadable(stream) {
		const state = stream._readableState;
		debug("endReadable", state.endEmitted);
		if (!state.endEmitted) {
			state.ended = true;
			process.nextTick(endReadableNT, state, stream);
		}
	}
	function endReadableNT(state, stream) {
		debug("endReadableNT", state.endEmitted, state.length);
		if (!state.errored && !state.closeEmitted && !state.endEmitted && state.length === 0) {
			state.endEmitted = true;
			stream.emit("end");
			if (stream.writable && stream.allowHalfOpen === false) process.nextTick(endWritableNT, stream);
			else if (state.autoDestroy) {
				const wState = stream._writableState;
				if (!wState || wState.autoDestroy && (wState.finished || wState.writable === false)) stream.destroy();
			}
		}
	}
	function endWritableNT(stream) {
		if (stream.writable && !stream.writableEnded && !stream.destroyed) stream.end();
	}
	Readable.from = function(iterable, opts) {
		return from(Readable, iterable, opts);
	};
	var webStreamsAdapters;
	function lazyWebStreams() {
		if (webStreamsAdapters === void 0) webStreamsAdapters = {};
		return webStreamsAdapters;
	}
	Readable.fromWeb = function(readableStream, options) {
		return lazyWebStreams().newStreamReadableFromReadableStream(readableStream, options);
	};
	Readable.toWeb = function(streamReadable, options) {
		return lazyWebStreams().newReadableStreamFromStreamReadable(streamReadable, options);
	};
	Readable.wrap = function(src, options) {
		var _ref, _src$readableObjectMo;
		return new Readable({
			objectMode: (_ref = (_src$readableObjectMo = src.readableObjectMode) !== null && _src$readableObjectMo !== void 0 ? _src$readableObjectMo : src.objectMode) !== null && _ref !== void 0 ? _ref : true,
			...options,
			destroy(err, callback) {
				destroyImpl.destroyer(src, err);
				callback(err);
			}
		}).wrap(src);
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/writable.js
var require_writable = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var { ArrayPrototypeSlice, Error, FunctionPrototypeSymbolHasInstance, ObjectDefineProperty, ObjectDefineProperties, ObjectSetPrototypeOf, StringPrototypeToLowerCase, Symbol, SymbolHasInstance } = require_primordials();
	module.exports = Writable;
	Writable.WritableState = WritableState;
	var { EventEmitter: EE } = (init_events(), __toCommonJS(events_exports));
	var Stream = require_legacy().Stream;
	var { Buffer } = (init_buffer(), __toCommonJS(buffer_exports));
	var destroyImpl = require_destroy();
	var { addAbortSignal } = require_add_abort_signal();
	var { getHighWaterMark, getDefaultHighWaterMark } = require_state();
	var { ERR_INVALID_ARG_TYPE, ERR_METHOD_NOT_IMPLEMENTED, ERR_MULTIPLE_CALLBACK, ERR_STREAM_CANNOT_PIPE, ERR_STREAM_DESTROYED, ERR_STREAM_ALREADY_FINISHED, ERR_STREAM_NULL_VALUES, ERR_STREAM_WRITE_AFTER_END, ERR_UNKNOWN_ENCODING } = require_errors().codes;
	var { errorOrDestroy } = destroyImpl;
	ObjectSetPrototypeOf(Writable.prototype, Stream.prototype);
	ObjectSetPrototypeOf(Writable, Stream);
	function nop() {}
	var kOnFinished = Symbol("kOnFinished");
	function WritableState(options, stream, isDuplex) {
		if (typeof isDuplex !== "boolean") isDuplex = stream instanceof require_duplex();
		this.objectMode = !!(options && options.objectMode);
		if (isDuplex) this.objectMode = this.objectMode || !!(options && options.writableObjectMode);
		this.highWaterMark = options ? getHighWaterMark(this, options, "writableHighWaterMark", isDuplex) : getDefaultHighWaterMark(false);
		this.finalCalled = false;
		this.needDrain = false;
		this.ending = false;
		this.ended = false;
		this.finished = false;
		this.destroyed = false;
		const noDecode = !!(options && options.decodeStrings === false);
		this.decodeStrings = !noDecode;
		this.defaultEncoding = options && options.defaultEncoding || "utf8";
		this.length = 0;
		this.writing = false;
		this.corked = 0;
		this.sync = true;
		this.bufferProcessing = false;
		this.onwrite = onwrite.bind(void 0, stream);
		this.writecb = null;
		this.writelen = 0;
		this.afterWriteTickInfo = null;
		resetBuffer(this);
		this.pendingcb = 0;
		this.constructed = true;
		this.prefinished = false;
		this.errorEmitted = false;
		this.emitClose = !options || options.emitClose !== false;
		this.autoDestroy = !options || options.autoDestroy !== false;
		this.errored = null;
		this.closed = false;
		this.closeEmitted = false;
		this[kOnFinished] = [];
	}
	function resetBuffer(state) {
		state.buffered = [];
		state.bufferedIndex = 0;
		state.allBuffers = true;
		state.allNoop = true;
	}
	WritableState.prototype.getBuffer = function getBuffer() {
		return ArrayPrototypeSlice(this.buffered, this.bufferedIndex);
	};
	ObjectDefineProperty(WritableState.prototype, "bufferedRequestCount", {
		__proto__: null,
		get() {
			return this.buffered.length - this.bufferedIndex;
		}
	});
	function Writable(options) {
		const isDuplex = this instanceof require_duplex();
		if (!isDuplex && !FunctionPrototypeSymbolHasInstance(Writable, this)) return new Writable(options);
		this._writableState = new WritableState(options, this, isDuplex);
		if (options) {
			if (typeof options.write === "function") this._write = options.write;
			if (typeof options.writev === "function") this._writev = options.writev;
			if (typeof options.destroy === "function") this._destroy = options.destroy;
			if (typeof options.final === "function") this._final = options.final;
			if (typeof options.construct === "function") this._construct = options.construct;
			if (options.signal) addAbortSignal(options.signal, this);
		}
		Stream.call(this, options);
		destroyImpl.construct(this, () => {
			const state = this._writableState;
			if (!state.writing) clearBuffer(this, state);
			finishMaybe(this, state);
		});
	}
	ObjectDefineProperty(Writable, SymbolHasInstance, {
		__proto__: null,
		value: function(object) {
			if (FunctionPrototypeSymbolHasInstance(this, object)) return true;
			if (this !== Writable) return false;
			return object && object._writableState instanceof WritableState;
		}
	});
	Writable.prototype.pipe = function() {
		errorOrDestroy(this, new ERR_STREAM_CANNOT_PIPE());
	};
	function _write(stream, chunk, encoding, cb) {
		const state = stream._writableState;
		if (typeof encoding === "function") {
			cb = encoding;
			encoding = state.defaultEncoding;
		} else {
			if (!encoding) encoding = state.defaultEncoding;
			else if (encoding !== "buffer" && !Buffer.isEncoding(encoding)) throw new ERR_UNKNOWN_ENCODING(encoding);
			if (typeof cb !== "function") cb = nop;
		}
		if (chunk === null) throw new ERR_STREAM_NULL_VALUES();
		else if (!state.objectMode) if (typeof chunk === "string") {
			if (state.decodeStrings !== false) {
				chunk = Buffer.from(chunk, encoding);
				encoding = "buffer";
			}
		} else if (chunk instanceof Buffer) encoding = "buffer";
		else if (Stream._isUint8Array(chunk)) {
			chunk = Stream._uint8ArrayToBuffer(chunk);
			encoding = "buffer";
		} else throw new ERR_INVALID_ARG_TYPE("chunk", [
			"string",
			"Buffer",
			"Uint8Array"
		], chunk);
		let err;
		if (state.ending) err = new ERR_STREAM_WRITE_AFTER_END();
		else if (state.destroyed) err = new ERR_STREAM_DESTROYED("write");
		if (err) {
			process.nextTick(cb, err);
			errorOrDestroy(stream, err, true);
			return err;
		}
		state.pendingcb++;
		return writeOrBuffer(stream, state, chunk, encoding, cb);
	}
	Writable.prototype.write = function(chunk, encoding, cb) {
		return _write(this, chunk, encoding, cb) === true;
	};
	Writable.prototype.cork = function() {
		this._writableState.corked++;
	};
	Writable.prototype.uncork = function() {
		const state = this._writableState;
		if (state.corked) {
			state.corked--;
			if (!state.writing) clearBuffer(this, state);
		}
	};
	Writable.prototype.setDefaultEncoding = function setDefaultEncoding(encoding) {
		if (typeof encoding === "string") encoding = StringPrototypeToLowerCase(encoding);
		if (!Buffer.isEncoding(encoding)) throw new ERR_UNKNOWN_ENCODING(encoding);
		this._writableState.defaultEncoding = encoding;
		return this;
	};
	function writeOrBuffer(stream, state, chunk, encoding, callback) {
		const len = state.objectMode ? 1 : chunk.length;
		state.length += len;
		const ret = state.length < state.highWaterMark;
		if (!ret) state.needDrain = true;
		if (state.writing || state.corked || state.errored || !state.constructed) {
			state.buffered.push({
				chunk,
				encoding,
				callback
			});
			if (state.allBuffers && encoding !== "buffer") state.allBuffers = false;
			if (state.allNoop && callback !== nop) state.allNoop = false;
		} else {
			state.writelen = len;
			state.writecb = callback;
			state.writing = true;
			state.sync = true;
			stream._write(chunk, encoding, state.onwrite);
			state.sync = false;
		}
		return ret && !state.errored && !state.destroyed;
	}
	function doWrite(stream, state, writev, len, chunk, encoding, cb) {
		state.writelen = len;
		state.writecb = cb;
		state.writing = true;
		state.sync = true;
		if (state.destroyed) state.onwrite(new ERR_STREAM_DESTROYED("write"));
		else if (writev) stream._writev(chunk, state.onwrite);
		else stream._write(chunk, encoding, state.onwrite);
		state.sync = false;
	}
	function onwriteError(stream, state, er, cb) {
		--state.pendingcb;
		cb(er);
		errorBuffer(state);
		errorOrDestroy(stream, er);
	}
	function onwrite(stream, er) {
		const state = stream._writableState;
		const sync = state.sync;
		const cb = state.writecb;
		if (typeof cb !== "function") {
			errorOrDestroy(stream, new ERR_MULTIPLE_CALLBACK());
			return;
		}
		state.writing = false;
		state.writecb = null;
		state.length -= state.writelen;
		state.writelen = 0;
		if (er) {
			er.stack;
			if (!state.errored) state.errored = er;
			if (stream._readableState && !stream._readableState.errored) stream._readableState.errored = er;
			if (sync) process.nextTick(onwriteError, stream, state, er, cb);
			else onwriteError(stream, state, er, cb);
		} else {
			if (state.buffered.length > state.bufferedIndex) clearBuffer(stream, state);
			if (sync) if (state.afterWriteTickInfo !== null && state.afterWriteTickInfo.cb === cb) state.afterWriteTickInfo.count++;
			else {
				state.afterWriteTickInfo = {
					count: 1,
					cb,
					stream,
					state
				};
				process.nextTick(afterWriteTick, state.afterWriteTickInfo);
			}
			else afterWrite(stream, state, 1, cb);
		}
	}
	function afterWriteTick({ stream, state, count, cb }) {
		state.afterWriteTickInfo = null;
		return afterWrite(stream, state, count, cb);
	}
	function afterWrite(stream, state, count, cb) {
		if (!state.ending && !stream.destroyed && state.length === 0 && state.needDrain) {
			state.needDrain = false;
			stream.emit("drain");
		}
		while (count-- > 0) {
			state.pendingcb--;
			cb();
		}
		if (state.destroyed) errorBuffer(state);
		finishMaybe(stream, state);
	}
	function errorBuffer(state) {
		if (state.writing) return;
		for (let n = state.bufferedIndex; n < state.buffered.length; ++n) {
			var _state$errored;
			const { chunk, callback } = state.buffered[n];
			const len = state.objectMode ? 1 : chunk.length;
			state.length -= len;
			callback((_state$errored = state.errored) !== null && _state$errored !== void 0 ? _state$errored : new ERR_STREAM_DESTROYED("write"));
		}
		const onfinishCallbacks = state[kOnFinished].splice(0);
		for (let i = 0; i < onfinishCallbacks.length; i++) {
			var _state$errored2;
			onfinishCallbacks[i]((_state$errored2 = state.errored) !== null && _state$errored2 !== void 0 ? _state$errored2 : new ERR_STREAM_DESTROYED("end"));
		}
		resetBuffer(state);
	}
	function clearBuffer(stream, state) {
		if (state.corked || state.bufferProcessing || state.destroyed || !state.constructed) return;
		const { buffered, bufferedIndex, objectMode } = state;
		const bufferedLength = buffered.length - bufferedIndex;
		if (!bufferedLength) return;
		let i = bufferedIndex;
		state.bufferProcessing = true;
		if (bufferedLength > 1 && stream._writev) {
			state.pendingcb -= bufferedLength - 1;
			const callback = state.allNoop ? nop : (err) => {
				for (let n = i; n < buffered.length; ++n) buffered[n].callback(err);
			};
			const chunks = state.allNoop && i === 0 ? buffered : ArrayPrototypeSlice(buffered, i);
			chunks.allBuffers = state.allBuffers;
			doWrite(stream, state, true, state.length, chunks, "", callback);
			resetBuffer(state);
		} else {
			do {
				const { chunk, encoding, callback } = buffered[i];
				buffered[i++] = null;
				doWrite(stream, state, false, objectMode ? 1 : chunk.length, chunk, encoding, callback);
			} while (i < buffered.length && !state.writing);
			if (i === buffered.length) resetBuffer(state);
			else if (i > 256) {
				buffered.splice(0, i);
				state.bufferedIndex = 0;
			} else state.bufferedIndex = i;
		}
		state.bufferProcessing = false;
	}
	Writable.prototype._write = function(chunk, encoding, cb) {
		if (this._writev) this._writev([{
			chunk,
			encoding
		}], cb);
		else throw new ERR_METHOD_NOT_IMPLEMENTED("_write()");
	};
	Writable.prototype._writev = null;
	Writable.prototype.end = function(chunk, encoding, cb) {
		const state = this._writableState;
		if (typeof chunk === "function") {
			cb = chunk;
			chunk = null;
			encoding = null;
		} else if (typeof encoding === "function") {
			cb = encoding;
			encoding = null;
		}
		let err;
		if (chunk !== null && chunk !== void 0) {
			const ret = _write(this, chunk, encoding);
			if (ret instanceof Error) err = ret;
		}
		if (state.corked) {
			state.corked = 1;
			this.uncork();
		}
		if (err) {} else if (!state.errored && !state.ending) {
			state.ending = true;
			finishMaybe(this, state, true);
			state.ended = true;
		} else if (state.finished) err = new ERR_STREAM_ALREADY_FINISHED("end");
		else if (state.destroyed) err = new ERR_STREAM_DESTROYED("end");
		if (typeof cb === "function") if (err || state.finished) process.nextTick(cb, err);
		else state[kOnFinished].push(cb);
		return this;
	};
	function needFinish(state) {
		return state.ending && !state.destroyed && state.constructed && state.length === 0 && !state.errored && state.buffered.length === 0 && !state.finished && !state.writing && !state.errorEmitted && !state.closeEmitted;
	}
	function callFinal(stream, state) {
		let called = false;
		function onFinish(err) {
			if (called) {
				errorOrDestroy(stream, err !== null && err !== void 0 ? err : ERR_MULTIPLE_CALLBACK());
				return;
			}
			called = true;
			state.pendingcb--;
			if (err) {
				const onfinishCallbacks = state[kOnFinished].splice(0);
				for (let i = 0; i < onfinishCallbacks.length; i++) onfinishCallbacks[i](err);
				errorOrDestroy(stream, err, state.sync);
			} else if (needFinish(state)) {
				state.prefinished = true;
				stream.emit("prefinish");
				state.pendingcb++;
				process.nextTick(finish, stream, state);
			}
		}
		state.sync = true;
		state.pendingcb++;
		try {
			stream._final(onFinish);
		} catch (err) {
			onFinish(err);
		}
		state.sync = false;
	}
	function prefinish(stream, state) {
		if (!state.prefinished && !state.finalCalled) if (typeof stream._final === "function" && !state.destroyed) {
			state.finalCalled = true;
			callFinal(stream, state);
		} else {
			state.prefinished = true;
			stream.emit("prefinish");
		}
	}
	function finishMaybe(stream, state, sync) {
		if (needFinish(state)) {
			prefinish(stream, state);
			if (state.pendingcb === 0) {
				if (sync) {
					state.pendingcb++;
					process.nextTick((stream, state) => {
						if (needFinish(state)) finish(stream, state);
						else state.pendingcb--;
					}, stream, state);
				} else if (needFinish(state)) {
					state.pendingcb++;
					finish(stream, state);
				}
			}
		}
	}
	function finish(stream, state) {
		state.pendingcb--;
		state.finished = true;
		const onfinishCallbacks = state[kOnFinished].splice(0);
		for (let i = 0; i < onfinishCallbacks.length; i++) onfinishCallbacks[i]();
		stream.emit("finish");
		if (state.autoDestroy) {
			const rState = stream._readableState;
			if (!rState || rState.autoDestroy && (rState.endEmitted || rState.readable === false)) stream.destroy();
		}
	}
	ObjectDefineProperties(Writable.prototype, {
		closed: {
			__proto__: null,
			get() {
				return this._writableState ? this._writableState.closed : false;
			}
		},
		destroyed: {
			__proto__: null,
			get() {
				return this._writableState ? this._writableState.destroyed : false;
			},
			set(value) {
				if (this._writableState) this._writableState.destroyed = value;
			}
		},
		writable: {
			__proto__: null,
			get() {
				const w = this._writableState;
				return !!w && w.writable !== false && !w.destroyed && !w.errored && !w.ending && !w.ended;
			},
			set(val) {
				if (this._writableState) this._writableState.writable = !!val;
			}
		},
		writableFinished: {
			__proto__: null,
			get() {
				return this._writableState ? this._writableState.finished : false;
			}
		},
		writableObjectMode: {
			__proto__: null,
			get() {
				return this._writableState ? this._writableState.objectMode : false;
			}
		},
		writableBuffer: {
			__proto__: null,
			get() {
				return this._writableState && this._writableState.getBuffer();
			}
		},
		writableEnded: {
			__proto__: null,
			get() {
				return this._writableState ? this._writableState.ending : false;
			}
		},
		writableNeedDrain: {
			__proto__: null,
			get() {
				const wState = this._writableState;
				if (!wState) return false;
				return !wState.destroyed && !wState.ending && wState.needDrain;
			}
		},
		writableHighWaterMark: {
			__proto__: null,
			get() {
				return this._writableState && this._writableState.highWaterMark;
			}
		},
		writableCorked: {
			__proto__: null,
			get() {
				return this._writableState ? this._writableState.corked : 0;
			}
		},
		writableLength: {
			__proto__: null,
			get() {
				return this._writableState && this._writableState.length;
			}
		},
		errored: {
			__proto__: null,
			enumerable: false,
			get() {
				return this._writableState ? this._writableState.errored : null;
			}
		},
		writableAborted: {
			__proto__: null,
			enumerable: false,
			get: function() {
				return !!(this._writableState.writable !== false && (this._writableState.destroyed || this._writableState.errored) && !this._writableState.finished);
			}
		}
	});
	var destroy = destroyImpl.destroy;
	Writable.prototype.destroy = function(err, cb) {
		const state = this._writableState;
		if (!state.destroyed && (state.bufferedIndex < state.buffered.length || state[kOnFinished].length)) process.nextTick(errorBuffer, state);
		destroy.call(this, err, cb);
		return this;
	};
	Writable.prototype._undestroy = destroyImpl.undestroy;
	Writable.prototype._destroy = function(err, cb) {
		cb(err);
	};
	Writable.prototype[EE.captureRejectionSymbol] = function(err) {
		this.destroy(err);
	};
	var webStreamsAdapters;
	function lazyWebStreams() {
		if (webStreamsAdapters === void 0) webStreamsAdapters = {};
		return webStreamsAdapters;
	}
	Writable.fromWeb = function(writableStream, options) {
		return lazyWebStreams().newStreamWritableFromWritableStream(writableStream, options);
	};
	Writable.toWeb = function(streamWritable) {
		return lazyWebStreams().newWritableStreamFromStreamWritable(streamWritable);
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/duplexify.js
var require_duplexify = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var bufferModule = (init_buffer(), __toCommonJS(buffer_exports));
	var { isReadable, isWritable, isIterable, isNodeStream, isReadableNodeStream, isWritableNodeStream, isDuplexNodeStream, isReadableStream, isWritableStream } = require_utils();
	var eos = require_end_of_stream();
	var { AbortError, codes: { ERR_INVALID_ARG_TYPE, ERR_INVALID_RETURN_VALUE } } = require_errors();
	var { destroyer } = require_destroy();
	var Duplex = require_duplex();
	var Readable = require_readable();
	var Writable = require_writable();
	var { createDeferredPromise } = require_util();
	var from = require_from();
	var Blob = globalThis.Blob || bufferModule.Blob;
	var isBlob = typeof Blob !== "undefined" ? function isBlob(b) {
		return b instanceof Blob;
	} : function isBlob(b) {
		return false;
	};
	var AbortController = globalThis.AbortController || require_browser$2().AbortController;
	var { FunctionPrototypeCall } = require_primordials();
	var Duplexify = class extends Duplex {
		constructor(options) {
			super(options);
			if ((options === null || options === void 0 ? void 0 : options.readable) === false) {
				this._readableState.readable = false;
				this._readableState.ended = true;
				this._readableState.endEmitted = true;
			}
			if ((options === null || options === void 0 ? void 0 : options.writable) === false) {
				this._writableState.writable = false;
				this._writableState.ending = true;
				this._writableState.ended = true;
				this._writableState.finished = true;
			}
		}
	};
	module.exports = function duplexify(body, name) {
		if (isDuplexNodeStream(body)) return body;
		if (isReadableNodeStream(body)) return _duplexify({ readable: body });
		if (isWritableNodeStream(body)) return _duplexify({ writable: body });
		if (isNodeStream(body)) return _duplexify({
			writable: false,
			readable: false
		});
		if (isReadableStream(body)) return _duplexify({ readable: Readable.fromWeb(body) });
		if (isWritableStream(body)) return _duplexify({ writable: Writable.fromWeb(body) });
		if (typeof body === "function") {
			const { value, write, final, destroy } = fromAsyncGen(body);
			if (isIterable(value)) return from(Duplexify, value, {
				objectMode: true,
				write,
				final,
				destroy
			});
			const then = value === null || value === void 0 ? void 0 : value.then;
			if (typeof then === "function") {
				let d;
				const promise = FunctionPrototypeCall(then, value, (val) => {
					if (val != null) throw new ERR_INVALID_RETURN_VALUE("nully", "body", val);
				}, (err) => {
					destroyer(d, err);
				});
				return d = new Duplexify({
					objectMode: true,
					readable: false,
					write,
					final(cb) {
						final(async () => {
							try {
								await promise;
								process.nextTick(cb, null);
							} catch (err) {
								process.nextTick(cb, err);
							}
						});
					},
					destroy
				});
			}
			throw new ERR_INVALID_RETURN_VALUE("Iterable, AsyncIterable or AsyncFunction", name, value);
		}
		if (isBlob(body)) return duplexify(body.arrayBuffer());
		if (isIterable(body)) return from(Duplexify, body, {
			objectMode: true,
			writable: false
		});
		if (isReadableStream(body === null || body === void 0 ? void 0 : body.readable) && isWritableStream(body === null || body === void 0 ? void 0 : body.writable)) return Duplexify.fromWeb(body);
		if (typeof (body === null || body === void 0 ? void 0 : body.writable) === "object" || typeof (body === null || body === void 0 ? void 0 : body.readable) === "object") return _duplexify({
			readable: body !== null && body !== void 0 && body.readable ? isReadableNodeStream(body === null || body === void 0 ? void 0 : body.readable) ? body === null || body === void 0 ? void 0 : body.readable : duplexify(body.readable) : void 0,
			writable: body !== null && body !== void 0 && body.writable ? isWritableNodeStream(body === null || body === void 0 ? void 0 : body.writable) ? body === null || body === void 0 ? void 0 : body.writable : duplexify(body.writable) : void 0
		});
		const then = body === null || body === void 0 ? void 0 : body.then;
		if (typeof then === "function") {
			let d;
			FunctionPrototypeCall(then, body, (val) => {
				if (val != null) d.push(val);
				d.push(null);
			}, (err) => {
				destroyer(d, err);
			});
			return d = new Duplexify({
				objectMode: true,
				writable: false,
				read() {}
			});
		}
		throw new ERR_INVALID_ARG_TYPE(name, [
			"Blob",
			"ReadableStream",
			"WritableStream",
			"Stream",
			"Iterable",
			"AsyncIterable",
			"Function",
			"{ readable, writable } pair",
			"Promise"
		], body);
	};
	function fromAsyncGen(fn) {
		let { promise, resolve } = createDeferredPromise();
		const ac = new AbortController();
		const signal = ac.signal;
		return {
			value: fn((async function* () {
				while (true) {
					const _promise = promise;
					promise = null;
					const { chunk, done, cb } = await _promise;
					process.nextTick(cb);
					if (done) return;
					if (signal.aborted) throw new AbortError(void 0, { cause: signal.reason });
					({promise, resolve} = createDeferredPromise());
					yield chunk;
				}
			})(), { signal }),
			write(chunk, encoding, cb) {
				const _resolve = resolve;
				resolve = null;
				_resolve({
					chunk,
					done: false,
					cb
				});
			},
			final(cb) {
				const _resolve = resolve;
				resolve = null;
				_resolve({
					done: true,
					cb
				});
			},
			destroy(err, cb) {
				ac.abort();
				cb(err);
			}
		};
	}
	function _duplexify(pair) {
		const r = pair.readable && typeof pair.readable.read !== "function" ? Readable.wrap(pair.readable) : pair.readable;
		const w = pair.writable;
		let readable = !!isReadable(r);
		let writable = !!isWritable(w);
		let ondrain;
		let onfinish;
		let onreadable;
		let onclose;
		let d;
		function onfinished(err) {
			const cb = onclose;
			onclose = null;
			if (cb) cb(err);
			else if (err) d.destroy(err);
		}
		d = new Duplexify({
			readableObjectMode: !!(r !== null && r !== void 0 && r.readableObjectMode),
			writableObjectMode: !!(w !== null && w !== void 0 && w.writableObjectMode),
			readable,
			writable
		});
		if (writable) {
			eos(w, (err) => {
				writable = false;
				if (err) destroyer(r, err);
				onfinished(err);
			});
			d._write = function(chunk, encoding, callback) {
				if (w.write(chunk, encoding)) callback();
				else ondrain = callback;
			};
			d._final = function(callback) {
				w.end();
				onfinish = callback;
			};
			w.on("drain", function() {
				if (ondrain) {
					const cb = ondrain;
					ondrain = null;
					cb();
				}
			});
			w.on("finish", function() {
				if (onfinish) {
					const cb = onfinish;
					onfinish = null;
					cb();
				}
			});
		}
		if (readable) {
			eos(r, (err) => {
				readable = false;
				if (err) destroyer(r, err);
				onfinished(err);
			});
			r.on("readable", function() {
				if (onreadable) {
					const cb = onreadable;
					onreadable = null;
					cb();
				}
			});
			r.on("end", function() {
				d.push(null);
			});
			d._read = function() {
				while (true) {
					const buf = r.read();
					if (buf === null) {
						onreadable = d._read;
						return;
					}
					if (!d.push(buf)) return;
				}
			};
		}
		d._destroy = function(err, callback) {
			if (!err && onclose !== null) err = new AbortError();
			onreadable = null;
			ondrain = null;
			onfinish = null;
			if (onclose === null) callback(err);
			else {
				onclose = callback;
				destroyer(w, err);
				destroyer(r, err);
			}
		};
		return d;
	}
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/duplex.js
var require_duplex = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { ObjectDefineProperties, ObjectGetOwnPropertyDescriptor, ObjectKeys, ObjectSetPrototypeOf } = require_primordials();
	module.exports = Duplex;
	var Readable = require_readable();
	var Writable = require_writable();
	ObjectSetPrototypeOf(Duplex.prototype, Readable.prototype);
	ObjectSetPrototypeOf(Duplex, Readable);
	{
		const keys = ObjectKeys(Writable.prototype);
		for (let i = 0; i < keys.length; i++) {
			const method = keys[i];
			if (!Duplex.prototype[method]) Duplex.prototype[method] = Writable.prototype[method];
		}
	}
	function Duplex(options) {
		if (!(this instanceof Duplex)) return new Duplex(options);
		Readable.call(this, options);
		Writable.call(this, options);
		if (options) {
			this.allowHalfOpen = options.allowHalfOpen !== false;
			if (options.readable === false) {
				this._readableState.readable = false;
				this._readableState.ended = true;
				this._readableState.endEmitted = true;
			}
			if (options.writable === false) {
				this._writableState.writable = false;
				this._writableState.ending = true;
				this._writableState.ended = true;
				this._writableState.finished = true;
			}
		} else this.allowHalfOpen = true;
	}
	ObjectDefineProperties(Duplex.prototype, {
		writable: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writable")
		},
		writableHighWaterMark: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableHighWaterMark")
		},
		writableObjectMode: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableObjectMode")
		},
		writableBuffer: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableBuffer")
		},
		writableLength: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableLength")
		},
		writableFinished: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableFinished")
		},
		writableCorked: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableCorked")
		},
		writableEnded: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableEnded")
		},
		writableNeedDrain: {
			__proto__: null,
			...ObjectGetOwnPropertyDescriptor(Writable.prototype, "writableNeedDrain")
		},
		destroyed: {
			__proto__: null,
			get() {
				if (this._readableState === void 0 || this._writableState === void 0) return false;
				return this._readableState.destroyed && this._writableState.destroyed;
			},
			set(value) {
				if (this._readableState && this._writableState) {
					this._readableState.destroyed = value;
					this._writableState.destroyed = value;
				}
			}
		}
	});
	var webStreamsAdapters;
	function lazyWebStreams() {
		if (webStreamsAdapters === void 0) webStreamsAdapters = {};
		return webStreamsAdapters;
	}
	Duplex.fromWeb = function(pair, options) {
		return lazyWebStreams().newStreamDuplexFromReadableWritablePair(pair, options);
	};
	Duplex.toWeb = function(duplex) {
		return lazyWebStreams().newReadableWritablePairFromDuplex(duplex);
	};
	var duplexify;
	Duplex.from = function(body) {
		if (!duplexify) duplexify = require_duplexify();
		return duplexify(body, "body");
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/transform.js
var require_transform = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { ObjectSetPrototypeOf, Symbol } = require_primordials();
	module.exports = Transform;
	var { ERR_METHOD_NOT_IMPLEMENTED } = require_errors().codes;
	var Duplex = require_duplex();
	var { getHighWaterMark } = require_state();
	ObjectSetPrototypeOf(Transform.prototype, Duplex.prototype);
	ObjectSetPrototypeOf(Transform, Duplex);
	var kCallback = Symbol("kCallback");
	function Transform(options) {
		if (!(this instanceof Transform)) return new Transform(options);
		const readableHighWaterMark = options ? getHighWaterMark(this, options, "readableHighWaterMark", true) : null;
		if (readableHighWaterMark === 0) options = {
			...options,
			highWaterMark: null,
			readableHighWaterMark,
			writableHighWaterMark: options.writableHighWaterMark || 0
		};
		Duplex.call(this, options);
		this._readableState.sync = false;
		this[kCallback] = null;
		if (options) {
			if (typeof options.transform === "function") this._transform = options.transform;
			if (typeof options.flush === "function") this._flush = options.flush;
		}
		this.on("prefinish", prefinish);
	}
	function final(cb) {
		if (typeof this._flush === "function" && !this.destroyed) this._flush((er, data) => {
			if (er) {
				if (cb) cb(er);
				else this.destroy(er);
				return;
			}
			if (data != null) this.push(data);
			this.push(null);
			if (cb) cb();
		});
		else {
			this.push(null);
			if (cb) cb();
		}
	}
	function prefinish() {
		if (this._final !== final) final.call(this);
	}
	Transform.prototype._final = final;
	Transform.prototype._transform = function(chunk, encoding, callback) {
		throw new ERR_METHOD_NOT_IMPLEMENTED("_transform()");
	};
	Transform.prototype._write = function(chunk, encoding, callback) {
		const rState = this._readableState;
		const wState = this._writableState;
		const length = rState.length;
		this._transform(chunk, encoding, (err, val) => {
			if (err) {
				callback(err);
				return;
			}
			if (val != null) this.push(val);
			if (wState.ended || length === rState.length || rState.length < rState.highWaterMark) callback();
			else this[kCallback] = callback;
		});
	};
	Transform.prototype._read = function() {
		if (this[kCallback]) {
			const callback = this[kCallback];
			this[kCallback] = null;
			callback();
		}
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/passthrough.js
var require_passthrough = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { ObjectSetPrototypeOf } = require_primordials();
	module.exports = PassThrough;
	var Transform = require_transform();
	ObjectSetPrototypeOf(PassThrough.prototype, Transform.prototype);
	ObjectSetPrototypeOf(PassThrough, Transform);
	function PassThrough(options) {
		if (!(this instanceof PassThrough)) return new PassThrough(options);
		Transform.call(this, options);
	}
	PassThrough.prototype._transform = function(chunk, encoding, cb) {
		cb(null, chunk);
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/pipeline.js
var require_pipeline = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var process = require_browser$1();
	var { ArrayIsArray, Promise, SymbolAsyncIterator, SymbolDispose } = require_primordials();
	var eos = require_end_of_stream();
	var { once } = require_util();
	var destroyImpl = require_destroy();
	var Duplex = require_duplex();
	var { aggregateTwoErrors, codes: { ERR_INVALID_ARG_TYPE, ERR_INVALID_RETURN_VALUE, ERR_MISSING_ARGS, ERR_STREAM_DESTROYED, ERR_STREAM_PREMATURE_CLOSE }, AbortError } = require_errors();
	var { validateFunction, validateAbortSignal } = require_validators();
	var { isIterable, isReadable, isReadableNodeStream, isNodeStream, isTransformStream, isWebStream, isReadableStream, isReadableFinished } = require_utils();
	var AbortController = globalThis.AbortController || require_browser$2().AbortController;
	var PassThrough;
	var Readable;
	var addAbortListener;
	function destroyer(stream, reading, writing) {
		let finished = false;
		stream.on("close", () => {
			finished = true;
		});
		return {
			destroy: (err) => {
				if (finished) return;
				finished = true;
				destroyImpl.destroyer(stream, err || new ERR_STREAM_DESTROYED("pipe"));
			},
			cleanup: eos(stream, {
				readable: reading,
				writable: writing
			}, (err) => {
				finished = !err;
			})
		};
	}
	function popCallback(streams) {
		validateFunction(streams[streams.length - 1], "streams[stream.length - 1]");
		return streams.pop();
	}
	function makeAsyncIterable(val) {
		if (isIterable(val)) return val;
		else if (isReadableNodeStream(val)) return fromReadable(val);
		throw new ERR_INVALID_ARG_TYPE("val", [
			"Readable",
			"Iterable",
			"AsyncIterable"
		], val);
	}
	async function* fromReadable(val) {
		if (!Readable) Readable = require_readable();
		yield* Readable.prototype[SymbolAsyncIterator].call(val);
	}
	async function pumpToNode(iterable, writable, finish, { end }) {
		let error;
		let onresolve = null;
		const resume = (err) => {
			if (err) error = err;
			if (onresolve) {
				const callback = onresolve;
				onresolve = null;
				callback();
			}
		};
		const wait = () => new Promise((resolve, reject) => {
			if (error) reject(error);
			else onresolve = () => {
				if (error) reject(error);
				else resolve();
			};
		});
		writable.on("drain", resume);
		const cleanup = eos(writable, { readable: false }, resume);
		try {
			if (writable.writableNeedDrain) await wait();
			for await (const chunk of iterable) if (!writable.write(chunk)) await wait();
			if (end) {
				writable.end();
				await wait();
			}
			finish();
		} catch (err) {
			finish(error !== err ? aggregateTwoErrors(error, err) : err);
		} finally {
			cleanup();
			writable.off("drain", resume);
		}
	}
	async function pumpToWeb(readable, writable, finish, { end }) {
		if (isTransformStream(writable)) writable = writable.writable;
		const writer = writable.getWriter();
		try {
			for await (const chunk of readable) {
				await writer.ready;
				writer.write(chunk).catch(() => {});
			}
			await writer.ready;
			if (end) await writer.close();
			finish();
		} catch (err) {
			try {
				await writer.abort(err);
				finish(err);
			} catch (err) {
				finish(err);
			}
		}
	}
	function pipeline(...streams) {
		return pipelineImpl(streams, once(popCallback(streams)));
	}
	function pipelineImpl(streams, callback, opts) {
		if (streams.length === 1 && ArrayIsArray(streams[0])) streams = streams[0];
		if (streams.length < 2) throw new ERR_MISSING_ARGS("streams");
		const ac = new AbortController();
		const signal = ac.signal;
		const outerSignal = opts === null || opts === void 0 ? void 0 : opts.signal;
		const lastStreamCleanup = [];
		validateAbortSignal(outerSignal, "options.signal");
		function abort() {
			finishImpl(new AbortError());
		}
		addAbortListener = addAbortListener || require_util().addAbortListener;
		let disposable;
		if (outerSignal) disposable = addAbortListener(outerSignal, abort);
		let error;
		let value;
		const destroys = [];
		let finishCount = 0;
		function finish(err) {
			finishImpl(err, --finishCount === 0);
		}
		function finishImpl(err, final) {
			var _disposable;
			if (err && (!error || error.code === "ERR_STREAM_PREMATURE_CLOSE")) error = err;
			if (!error && !final) return;
			while (destroys.length) destroys.shift()(error);
			(_disposable = disposable) === null || _disposable === void 0 || _disposable[SymbolDispose]();
			ac.abort();
			if (final) {
				if (!error) lastStreamCleanup.forEach((fn) => fn());
				process.nextTick(callback, error, value);
			}
		}
		let ret;
		for (let i = 0; i < streams.length; i++) {
			const stream = streams[i];
			const reading = i < streams.length - 1;
			const writing = i > 0;
			const end = reading || (opts === null || opts === void 0 ? void 0 : opts.end) !== false;
			const isLastStream = i === streams.length - 1;
			if (isNodeStream(stream)) {
				if (end) {
					const { destroy, cleanup } = destroyer(stream, reading, writing);
					destroys.push(destroy);
					if (isReadable(stream) && isLastStream) lastStreamCleanup.push(cleanup);
				}
				function onError(err) {
					if (err && err.name !== "AbortError" && err.code !== "ERR_STREAM_PREMATURE_CLOSE") finish(err);
				}
				stream.on("error", onError);
				if (isReadable(stream) && isLastStream) lastStreamCleanup.push(() => {
					stream.removeListener("error", onError);
				});
			}
			if (i === 0) if (typeof stream === "function") {
				ret = stream({ signal });
				if (!isIterable(ret)) throw new ERR_INVALID_RETURN_VALUE("Iterable, AsyncIterable or Stream", "source", ret);
			} else if (isIterable(stream) || isReadableNodeStream(stream) || isTransformStream(stream)) ret = stream;
			else ret = Duplex.from(stream);
			else if (typeof stream === "function") {
				if (isTransformStream(ret)) {
					var _ret;
					ret = makeAsyncIterable((_ret = ret) === null || _ret === void 0 ? void 0 : _ret.readable);
				} else ret = makeAsyncIterable(ret);
				ret = stream(ret, { signal });
				if (reading) {
					if (!isIterable(ret, true)) throw new ERR_INVALID_RETURN_VALUE("AsyncIterable", `transform[${i - 1}]`, ret);
				} else {
					var _ret2;
					if (!PassThrough) PassThrough = require_passthrough();
					const pt = new PassThrough({ objectMode: true });
					const then = (_ret2 = ret) === null || _ret2 === void 0 ? void 0 : _ret2.then;
					if (typeof then === "function") {
						finishCount++;
						then.call(ret, (val) => {
							value = val;
							if (val != null) pt.write(val);
							if (end) pt.end();
							process.nextTick(finish);
						}, (err) => {
							pt.destroy(err);
							process.nextTick(finish, err);
						});
					} else if (isIterable(ret, true)) {
						finishCount++;
						pumpToNode(ret, pt, finish, { end });
					} else if (isReadableStream(ret) || isTransformStream(ret)) {
						const toRead = ret.readable || ret;
						finishCount++;
						pumpToNode(toRead, pt, finish, { end });
					} else throw new ERR_INVALID_RETURN_VALUE("AsyncIterable or Promise", "destination", ret);
					ret = pt;
					const { destroy, cleanup } = destroyer(ret, false, true);
					destroys.push(destroy);
					if (isLastStream) lastStreamCleanup.push(cleanup);
				}
			} else if (isNodeStream(stream)) {
				if (isReadableNodeStream(ret)) {
					finishCount += 2;
					const cleanup = pipe(ret, stream, finish, { end });
					if (isReadable(stream) && isLastStream) lastStreamCleanup.push(cleanup);
				} else if (isTransformStream(ret) || isReadableStream(ret)) {
					const toRead = ret.readable || ret;
					finishCount++;
					pumpToNode(toRead, stream, finish, { end });
				} else if (isIterable(ret)) {
					finishCount++;
					pumpToNode(ret, stream, finish, { end });
				} else throw new ERR_INVALID_ARG_TYPE("val", [
					"Readable",
					"Iterable",
					"AsyncIterable",
					"ReadableStream",
					"TransformStream"
				], ret);
				ret = stream;
			} else if (isWebStream(stream)) {
				if (isReadableNodeStream(ret)) {
					finishCount++;
					pumpToWeb(makeAsyncIterable(ret), stream, finish, { end });
				} else if (isReadableStream(ret) || isIterable(ret)) {
					finishCount++;
					pumpToWeb(ret, stream, finish, { end });
				} else if (isTransformStream(ret)) {
					finishCount++;
					pumpToWeb(ret.readable, stream, finish, { end });
				} else throw new ERR_INVALID_ARG_TYPE("val", [
					"Readable",
					"Iterable",
					"AsyncIterable",
					"ReadableStream",
					"TransformStream"
				], ret);
				ret = stream;
			} else ret = Duplex.from(stream);
		}
		if (signal !== null && signal !== void 0 && signal.aborted || outerSignal !== null && outerSignal !== void 0 && outerSignal.aborted) process.nextTick(abort);
		return ret;
	}
	function pipe(src, dst, finish, { end }) {
		let ended = false;
		dst.on("close", () => {
			if (!ended) finish(new ERR_STREAM_PREMATURE_CLOSE());
		});
		src.pipe(dst, { end: false });
		if (end) {
			function endFn() {
				ended = true;
				dst.end();
			}
			if (isReadableFinished(src)) process.nextTick(endFn);
			else src.once("end", endFn);
		} else finish();
		eos(src, {
			readable: true,
			writable: false
		}, (err) => {
			const rState = src._readableState;
			if (err && err.code === "ERR_STREAM_PREMATURE_CLOSE" && rState && rState.ended && !rState.errored && !rState.errorEmitted) src.once("end", finish).once("error", finish);
			else finish(err);
		});
		return eos(dst, {
			readable: false,
			writable: true
		}, finish);
	}
	module.exports = {
		pipelineImpl,
		pipeline
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/compose.js
var require_compose = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { pipeline } = require_pipeline();
	var Duplex = require_duplex();
	var { destroyer } = require_destroy();
	var { isNodeStream, isReadable, isWritable, isWebStream, isTransformStream, isWritableStream, isReadableStream } = require_utils();
	var { AbortError, codes: { ERR_INVALID_ARG_VALUE, ERR_MISSING_ARGS } } = require_errors();
	var eos = require_end_of_stream();
	module.exports = function compose(...streams) {
		if (streams.length === 0) throw new ERR_MISSING_ARGS("streams");
		if (streams.length === 1) return Duplex.from(streams[0]);
		const orgStreams = [...streams];
		if (typeof streams[0] === "function") streams[0] = Duplex.from(streams[0]);
		if (typeof streams[streams.length - 1] === "function") {
			const idx = streams.length - 1;
			streams[idx] = Duplex.from(streams[idx]);
		}
		for (let n = 0; n < streams.length; ++n) {
			if (!isNodeStream(streams[n]) && !isWebStream(streams[n])) continue;
			if (n < streams.length - 1 && !(isReadable(streams[n]) || isReadableStream(streams[n]) || isTransformStream(streams[n]))) throw new ERR_INVALID_ARG_VALUE(`streams[${n}]`, orgStreams[n], "must be readable");
			if (n > 0 && !(isWritable(streams[n]) || isWritableStream(streams[n]) || isTransformStream(streams[n]))) throw new ERR_INVALID_ARG_VALUE(`streams[${n}]`, orgStreams[n], "must be writable");
		}
		let ondrain;
		let onfinish;
		let onreadable;
		let onclose;
		let d;
		function onfinished(err) {
			const cb = onclose;
			onclose = null;
			if (cb) cb(err);
			else if (err) d.destroy(err);
			else if (!readable && !writable) d.destroy();
		}
		const head = streams[0];
		const tail = pipeline(streams, onfinished);
		const writable = !!(isWritable(head) || isWritableStream(head) || isTransformStream(head));
		const readable = !!(isReadable(tail) || isReadableStream(tail) || isTransformStream(tail));
		d = new Duplex({
			writableObjectMode: !!(head !== null && head !== void 0 && head.writableObjectMode),
			readableObjectMode: !!(tail !== null && tail !== void 0 && tail.readableObjectMode),
			writable,
			readable
		});
		if (writable) {
			if (isNodeStream(head)) {
				d._write = function(chunk, encoding, callback) {
					if (head.write(chunk, encoding)) callback();
					else ondrain = callback;
				};
				d._final = function(callback) {
					head.end();
					onfinish = callback;
				};
				head.on("drain", function() {
					if (ondrain) {
						const cb = ondrain;
						ondrain = null;
						cb();
					}
				});
			} else if (isWebStream(head)) {
				const writer = (isTransformStream(head) ? head.writable : head).getWriter();
				d._write = async function(chunk, encoding, callback) {
					try {
						await writer.ready;
						writer.write(chunk).catch(() => {});
						callback();
					} catch (err) {
						callback(err);
					}
				};
				d._final = async function(callback) {
					try {
						await writer.ready;
						writer.close().catch(() => {});
						onfinish = callback;
					} catch (err) {
						callback(err);
					}
				};
			}
			eos(isTransformStream(tail) ? tail.readable : tail, () => {
				if (onfinish) {
					const cb = onfinish;
					onfinish = null;
					cb();
				}
			});
		}
		if (readable) {
			if (isNodeStream(tail)) {
				tail.on("readable", function() {
					if (onreadable) {
						const cb = onreadable;
						onreadable = null;
						cb();
					}
				});
				tail.on("end", function() {
					d.push(null);
				});
				d._read = function() {
					while (true) {
						const buf = tail.read();
						if (buf === null) {
							onreadable = d._read;
							return;
						}
						if (!d.push(buf)) return;
					}
				};
			} else if (isWebStream(tail)) {
				const reader = (isTransformStream(tail) ? tail.readable : tail).getReader();
				d._read = async function() {
					while (true) try {
						const { value, done } = await reader.read();
						if (!d.push(value)) return;
						if (done) {
							d.push(null);
							return;
						}
					} catch {
						return;
					}
				};
			}
		}
		d._destroy = function(err, callback) {
			if (!err && onclose !== null) err = new AbortError();
			onreadable = null;
			ondrain = null;
			onfinish = null;
			if (onclose === null) callback(err);
			else {
				onclose = callback;
				if (isNodeStream(tail)) destroyer(tail, err);
			}
		};
		return d;
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/internal/streams/operators.js
var require_operators = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var AbortController = globalThis.AbortController || require_browser$2().AbortController;
	var { codes: { ERR_INVALID_ARG_VALUE, ERR_INVALID_ARG_TYPE, ERR_MISSING_ARGS, ERR_OUT_OF_RANGE }, AbortError } = require_errors();
	var { validateAbortSignal, validateInteger, validateObject } = require_validators();
	var kWeakHandler = require_primordials().Symbol("kWeak");
	var kResistStopPropagation = require_primordials().Symbol("kResistStopPropagation");
	var { finished } = require_end_of_stream();
	var staticCompose = require_compose();
	var { addAbortSignalNoValidate } = require_add_abort_signal();
	var { isWritable, isNodeStream } = require_utils();
	var { deprecate } = require_util();
	var { ArrayPrototypePush, Boolean, MathFloor, Number, NumberIsNaN, Promise, PromiseReject, PromiseResolve, PromisePrototypeThen, Symbol } = require_primordials();
	var kEmpty = Symbol("kEmpty");
	var kEof = Symbol("kEof");
	function compose(stream, options) {
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		if (isNodeStream(stream) && !isWritable(stream)) throw new ERR_INVALID_ARG_VALUE("stream", stream, "must be writable");
		const composedStream = staticCompose(this, stream);
		if (options !== null && options !== void 0 && options.signal) addAbortSignalNoValidate(options.signal, composedStream);
		return composedStream;
	}
	function map(fn, options) {
		if (typeof fn !== "function") throw new ERR_INVALID_ARG_TYPE("fn", ["Function", "AsyncFunction"], fn);
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		let concurrency = 1;
		if ((options === null || options === void 0 ? void 0 : options.concurrency) != null) concurrency = MathFloor(options.concurrency);
		let highWaterMark = concurrency - 1;
		if ((options === null || options === void 0 ? void 0 : options.highWaterMark) != null) highWaterMark = MathFloor(options.highWaterMark);
		validateInteger(concurrency, "options.concurrency", 1);
		validateInteger(highWaterMark, "options.highWaterMark", 0);
		highWaterMark += concurrency;
		return async function* map() {
			const signal = require_util().AbortSignalAny([options === null || options === void 0 ? void 0 : options.signal].filter(Boolean));
			const stream = this;
			const queue = [];
			const signalOpt = { signal };
			let next;
			let resume;
			let done = false;
			let cnt = 0;
			function onCatch() {
				done = true;
				afterItemProcessed();
			}
			function afterItemProcessed() {
				cnt -= 1;
				maybeResume();
			}
			function maybeResume() {
				if (resume && !done && cnt < concurrency && queue.length < highWaterMark) {
					resume();
					resume = null;
				}
			}
			async function pump() {
				try {
					for await (let val of stream) {
						if (done) return;
						if (signal.aborted) throw new AbortError();
						try {
							val = fn(val, signalOpt);
							if (val === kEmpty) continue;
							val = PromiseResolve(val);
						} catch (err) {
							val = PromiseReject(err);
						}
						cnt += 1;
						PromisePrototypeThen(val, afterItemProcessed, onCatch);
						queue.push(val);
						if (next) {
							next();
							next = null;
						}
						if (!done && (queue.length >= highWaterMark || cnt >= concurrency)) await new Promise((resolve) => {
							resume = resolve;
						});
					}
					queue.push(kEof);
				} catch (err) {
					const val = PromiseReject(err);
					PromisePrototypeThen(val, afterItemProcessed, onCatch);
					queue.push(val);
				} finally {
					done = true;
					if (next) {
						next();
						next = null;
					}
				}
			}
			pump();
			try {
				while (true) {
					while (queue.length > 0) {
						const val = await queue[0];
						if (val === kEof) return;
						if (signal.aborted) throw new AbortError();
						if (val !== kEmpty) yield val;
						queue.shift();
						maybeResume();
					}
					await new Promise((resolve) => {
						next = resolve;
					});
				}
			} finally {
				done = true;
				if (resume) {
					resume();
					resume = null;
				}
			}
		}.call(this);
	}
	function asIndexedPairs(options = void 0) {
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		return async function* asIndexedPairs() {
			let index = 0;
			for await (const val of this) {
				var _options$signal;
				if (options !== null && options !== void 0 && (_options$signal = options.signal) !== null && _options$signal !== void 0 && _options$signal.aborted) throw new AbortError({ cause: options.signal.reason });
				yield [index++, val];
			}
		}.call(this);
	}
	async function some(fn, options = void 0) {
		for await (const unused of filter.call(this, fn, options)) return true;
		return false;
	}
	async function every(fn, options = void 0) {
		if (typeof fn !== "function") throw new ERR_INVALID_ARG_TYPE("fn", ["Function", "AsyncFunction"], fn);
		return !await some.call(this, async (...args) => {
			return !await fn(...args);
		}, options);
	}
	async function find(fn, options) {
		for await (const result of filter.call(this, fn, options)) return result;
	}
	async function forEach(fn, options) {
		if (typeof fn !== "function") throw new ERR_INVALID_ARG_TYPE("fn", ["Function", "AsyncFunction"], fn);
		async function forEachFn(value, options) {
			await fn(value, options);
			return kEmpty;
		}
		for await (const unused of map.call(this, forEachFn, options));
	}
	function filter(fn, options) {
		if (typeof fn !== "function") throw new ERR_INVALID_ARG_TYPE("fn", ["Function", "AsyncFunction"], fn);
		async function filterFn(value, options) {
			if (await fn(value, options)) return value;
			return kEmpty;
		}
		return map.call(this, filterFn, options);
	}
	var ReduceAwareErrMissingArgs = class extends ERR_MISSING_ARGS {
		constructor() {
			super("reduce");
			this.message = "Reduce of an empty stream requires an initial value";
		}
	};
	async function reduce(reducer, initialValue, options) {
		var _options$signal2;
		if (typeof reducer !== "function") throw new ERR_INVALID_ARG_TYPE("reducer", ["Function", "AsyncFunction"], reducer);
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		let hasInitialValue = arguments.length > 1;
		if (options !== null && options !== void 0 && (_options$signal2 = options.signal) !== null && _options$signal2 !== void 0 && _options$signal2.aborted) {
			const err = new AbortError(void 0, { cause: options.signal.reason });
			this.once("error", () => {});
			await finished(this.destroy(err));
			throw err;
		}
		const ac = new AbortController();
		const signal = ac.signal;
		if (options !== null && options !== void 0 && options.signal) {
			const opts = {
				once: true,
				[kWeakHandler]: this,
				[kResistStopPropagation]: true
			};
			options.signal.addEventListener("abort", () => ac.abort(), opts);
		}
		let gotAnyItemFromStream = false;
		try {
			for await (const value of this) {
				var _options$signal3;
				gotAnyItemFromStream = true;
				if (options !== null && options !== void 0 && (_options$signal3 = options.signal) !== null && _options$signal3 !== void 0 && _options$signal3.aborted) throw new AbortError();
				if (!hasInitialValue) {
					initialValue = value;
					hasInitialValue = true;
				} else initialValue = await reducer(initialValue, value, { signal });
			}
			if (!gotAnyItemFromStream && !hasInitialValue) throw new ReduceAwareErrMissingArgs();
		} finally {
			ac.abort();
		}
		return initialValue;
	}
	async function toArray(options) {
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		const result = [];
		for await (const val of this) {
			var _options$signal4;
			if (options !== null && options !== void 0 && (_options$signal4 = options.signal) !== null && _options$signal4 !== void 0 && _options$signal4.aborted) throw new AbortError(void 0, { cause: options.signal.reason });
			ArrayPrototypePush(result, val);
		}
		return result;
	}
	function flatMap(fn, options) {
		const values = map.call(this, fn, options);
		return async function* flatMap() {
			for await (const val of values) yield* val;
		}.call(this);
	}
	function toIntegerOrInfinity(number) {
		number = Number(number);
		if (NumberIsNaN(number)) return 0;
		if (number < 0) throw new ERR_OUT_OF_RANGE("number", ">= 0", number);
		return number;
	}
	function drop(number, options = void 0) {
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		number = toIntegerOrInfinity(number);
		return async function* drop() {
			var _options$signal5;
			if (options !== null && options !== void 0 && (_options$signal5 = options.signal) !== null && _options$signal5 !== void 0 && _options$signal5.aborted) throw new AbortError();
			for await (const val of this) {
				var _options$signal6;
				if (options !== null && options !== void 0 && (_options$signal6 = options.signal) !== null && _options$signal6 !== void 0 && _options$signal6.aborted) throw new AbortError();
				if (number-- <= 0) yield val;
			}
		}.call(this);
	}
	function take(number, options = void 0) {
		if (options != null) validateObject(options, "options");
		if ((options === null || options === void 0 ? void 0 : options.signal) != null) validateAbortSignal(options.signal, "options.signal");
		number = toIntegerOrInfinity(number);
		return async function* take() {
			var _options$signal7;
			if (options !== null && options !== void 0 && (_options$signal7 = options.signal) !== null && _options$signal7 !== void 0 && _options$signal7.aborted) throw new AbortError();
			for await (const val of this) {
				var _options$signal8;
				if (options !== null && options !== void 0 && (_options$signal8 = options.signal) !== null && _options$signal8 !== void 0 && _options$signal8.aborted) throw new AbortError();
				if (number-- > 0) yield val;
				if (number <= 0) return;
			}
		}.call(this);
	}
	module.exports.streamReturningOperators = {
		asIndexedPairs: deprecate(asIndexedPairs, "readable.asIndexedPairs will be removed in a future version."),
		drop,
		filter,
		flatMap,
		map,
		take,
		compose
	};
	module.exports.promiseReturningOperators = {
		every,
		forEach,
		reduce,
		toArray,
		some,
		find
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/stream/promises.js
var require_promises = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { ArrayPrototypePop, Promise } = require_primordials();
	var { isIterable, isNodeStream, isWebStream } = require_utils();
	var { pipelineImpl: pl } = require_pipeline();
	var { finished } = require_end_of_stream();
	require_stream();
	function pipeline(...streams) {
		return new Promise((resolve, reject) => {
			let signal;
			let end;
			const lastArg = streams[streams.length - 1];
			if (lastArg && typeof lastArg === "object" && !isNodeStream(lastArg) && !isIterable(lastArg) && !isWebStream(lastArg)) {
				const options = ArrayPrototypePop(streams);
				signal = options.signal;
				end = options.end;
			}
			pl(streams, (err, value) => {
				if (err) reject(err);
				else resolve(value);
			}, {
				signal,
				end
			});
		});
	}
	module.exports = {
		finished,
		pipeline
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/stream.js
var require_stream = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var { Buffer } = (init_buffer(), __toCommonJS(buffer_exports));
	var { ObjectDefineProperty, ObjectKeys, ReflectApply } = require_primordials();
	var { promisify: { custom: customPromisify } } = require_util();
	var { streamReturningOperators, promiseReturningOperators } = require_operators();
	var { codes: { ERR_ILLEGAL_CONSTRUCTOR } } = require_errors();
	var compose = require_compose();
	var { setDefaultHighWaterMark, getDefaultHighWaterMark } = require_state();
	var { pipeline } = require_pipeline();
	var { destroyer } = require_destroy();
	var eos = require_end_of_stream();
	var promises = require_promises();
	var utils = require_utils();
	var Stream = module.exports = require_legacy().Stream;
	Stream.isDestroyed = utils.isDestroyed;
	Stream.isDisturbed = utils.isDisturbed;
	Stream.isErrored = utils.isErrored;
	Stream.isReadable = utils.isReadable;
	Stream.isWritable = utils.isWritable;
	Stream.Readable = require_readable();
	for (const key of ObjectKeys(streamReturningOperators)) {
		const op = streamReturningOperators[key];
		function fn(...args) {
			if (new.target) throw ERR_ILLEGAL_CONSTRUCTOR();
			return Stream.Readable.from(ReflectApply(op, this, args));
		}
		ObjectDefineProperty(fn, "name", {
			__proto__: null,
			value: op.name
		});
		ObjectDefineProperty(fn, "length", {
			__proto__: null,
			value: op.length
		});
		ObjectDefineProperty(Stream.Readable.prototype, key, {
			__proto__: null,
			value: fn,
			enumerable: false,
			configurable: true,
			writable: true
		});
	}
	for (const key of ObjectKeys(promiseReturningOperators)) {
		const op = promiseReturningOperators[key];
		function fn(...args) {
			if (new.target) throw ERR_ILLEGAL_CONSTRUCTOR();
			return ReflectApply(op, this, args);
		}
		ObjectDefineProperty(fn, "name", {
			__proto__: null,
			value: op.name
		});
		ObjectDefineProperty(fn, "length", {
			__proto__: null,
			value: op.length
		});
		ObjectDefineProperty(Stream.Readable.prototype, key, {
			__proto__: null,
			value: fn,
			enumerable: false,
			configurable: true,
			writable: true
		});
	}
	Stream.Writable = require_writable();
	Stream.Duplex = require_duplex();
	Stream.Transform = require_transform();
	Stream.PassThrough = require_passthrough();
	Stream.pipeline = pipeline;
	var { addAbortSignal } = require_add_abort_signal();
	Stream.addAbortSignal = addAbortSignal;
	Stream.finished = eos;
	Stream.destroy = destroyer;
	Stream.compose = compose;
	Stream.setDefaultHighWaterMark = setDefaultHighWaterMark;
	Stream.getDefaultHighWaterMark = getDefaultHighWaterMark;
	ObjectDefineProperty(Stream, "promises", {
		__proto__: null,
		configurable: true,
		enumerable: true,
		get() {
			return promises;
		}
	});
	ObjectDefineProperty(pipeline, customPromisify, {
		__proto__: null,
		enumerable: true,
		get() {
			return promises.pipeline;
		}
	});
	ObjectDefineProperty(eos, customPromisify, {
		__proto__: null,
		enumerable: true,
		get() {
			return promises.finished;
		}
	});
	Stream.Stream = Stream;
	Stream._isUint8Array = function isUint8Array(value) {
		return value instanceof Uint8Array;
	};
	Stream._uint8ArrayToBuffer = function _uint8ArrayToBuffer(chunk) {
		return Buffer.from(chunk.buffer, chunk.byteOffset, chunk.byteLength);
	};
}));
//#endregion
//#region node_modules/readable-stream/lib/ours/browser.js
var require_browser = /* @__PURE__ */ __commonJSMin(((exports, module) => {
	var CustomStream = require_stream();
	var promises = require_promises();
	var originalDestroy = CustomStream.Readable.destroy;
	module.exports = CustomStream.Readable;
	module.exports._uint8ArrayToBuffer = CustomStream._uint8ArrayToBuffer;
	module.exports._isUint8Array = CustomStream._isUint8Array;
	module.exports.isDisturbed = CustomStream.isDisturbed;
	module.exports.isErrored = CustomStream.isErrored;
	module.exports.isReadable = CustomStream.isReadable;
	module.exports.Readable = CustomStream.Readable;
	module.exports.Writable = CustomStream.Writable;
	module.exports.Duplex = CustomStream.Duplex;
	module.exports.Transform = CustomStream.Transform;
	module.exports.PassThrough = CustomStream.PassThrough;
	module.exports.addAbortSignal = CustomStream.addAbortSignal;
	module.exports.finished = CustomStream.finished;
	module.exports.destroy = CustomStream.destroy;
	module.exports.destroy = originalDestroy;
	module.exports.pipeline = CustomStream.pipeline;
	module.exports.compose = CustomStream.compose;
	Object.defineProperty(CustomStream, "promises", {
		configurable: true,
		enumerable: true,
		get() {
			return promises;
		}
	});
	module.exports.Stream = CustomStream.Stream;
	module.exports.default = module.exports;
}));
//#endregion
//#region node_modules/readable-web-to-node-stream/lib/index.js
var require_lib$1 = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.ReadableWebToNodeStream = void 0;
	var readable_stream_1 = require_browser();
	/**
	* Converts a Web-API stream into Node stream.Readable class
	* Node stream readable: https://nodejs.org/api/stream.html#stream_readable_streams
	* Web API readable-stream: https://developer.mozilla.org/en-US/docs/Web/API/ReadableStream
	* Node readable stream: https://nodejs.org/api/stream.html#stream_readable_streams
	*/
	var ReadableWebToNodeStream = class extends readable_stream_1.Readable {
		/**
		*
		* @param stream ReadableStream: https://developer.mozilla.org/en-US/docs/Web/API/ReadableStream
		*/
		constructor(stream) {
			super();
			this.bytesRead = 0;
			this.released = false;
			this.reader = stream.getReader();
		}
		/**
		* Implementation of readable._read(size).
		* When readable._read() is called, if data is available from the resource,
		* the implementation should begin pushing that data into the read queue
		* https://nodejs.org/api/stream.html#stream_readable_read_size_1
		*/
		_read() {
			if (this.released) {
				this.push(null);
				return;
			}
			this.pendingRead = this.reader.read().then((data) => {
				delete this.pendingRead;
				if (data.done || this.released) this.push(null);
				else {
					this.bytesRead += data.value.length;
					this.push(data.value);
				}
			}).catch((err) => {
				this.destroy(err);
			});
		}
		/**
		* If there is no unresolved read call to Web-API Readable​Stream immediately returns;
		* otherwise will wait until the read is resolved.
		*/
		async waitForReadToComplete() {
			if (this.pendingRead) await this.pendingRead;
		}
		/**
		* Close wrapper
		*/
		async close() {
			await this.syncAndRelease();
		}
		async syncAndRelease() {
			this.released = true;
			await this.waitForReadToComplete();
			await this.reader.releaseLock();
		}
	};
	exports.ReadableWebToNodeStream = ReadableWebToNodeStream;
}));
//#endregion
//#region node_modules/music-metadata-browser/lib/index.js
var require_lib = /* @__PURE__ */ __commonJSMin(((exports) => {
	Object.defineProperty(exports, "__esModule", { value: true });
	exports.fetchFromUrl = exports.parseBlob = exports.parseReadableStream = exports.parseNodeStream = exports.selectCover = exports.ratingToStars = exports.orderTags = exports.parseFromTokenizer = exports.parseBuffer = void 0;
	var initDebug = require_browser$3();
	var mm = require_core();
	var readable_web_to_node_stream_1 = require_lib$1();
	var debug = initDebug("music-metadata-browser:main");
	var core_1 = require_core();
	Object.defineProperty(exports, "parseBuffer", {
		enumerable: true,
		get: function() {
			return core_1.parseBuffer;
		}
	});
	Object.defineProperty(exports, "parseFromTokenizer", {
		enumerable: true,
		get: function() {
			return core_1.parseFromTokenizer;
		}
	});
	Object.defineProperty(exports, "orderTags", {
		enumerable: true,
		get: function() {
			return core_1.orderTags;
		}
	});
	Object.defineProperty(exports, "ratingToStars", {
		enumerable: true,
		get: function() {
			return core_1.ratingToStars;
		}
	});
	Object.defineProperty(exports, "selectCover", {
		enumerable: true,
		get: function() {
			return core_1.selectCover;
		}
	});
	/**
	* Parse audio Stream
	* @param stream - ReadableStream
	* @param contentType - MIME-Type
	* @param options - Parsing options
	* @returns Metadata
	*/
	exports.parseNodeStream = mm.parseStream;
	/**
	* Parse Web API ReadableStream: https://developer.mozilla.org/en-US/docs/Web/API/ReadableStream
	* @param stream - ReadableStream (web stream according WTWG Streams Standard)
	* @param fileInfo FileInfo object or MIME-Type
	* @param options - Parsing options
	* @returns Metadata
	*/
	async function parseReadableStream(stream, fileInfo, options) {
		const ns = new readable_web_to_node_stream_1.ReadableWebToNodeStream(stream);
		const res = await (0, exports.parseNodeStream)(ns, typeof fileInfo === "string" ? { mimeType: fileInfo } : fileInfo, options);
		await ns.close();
		return res;
	}
	exports.parseReadableStream = parseReadableStream;
	/**
	* Parse Web API File
	* @param blob - Blob to parse
	* @param options - Parsing options
	* @returns Metadata
	*/
	async function parseBlob(blob, options) {
		const fileInfo = {
			mimeType: blob.type,
			size: blob.size
		};
		if (blob instanceof File) fileInfo.path = blob.name;
		return parseReadableStream(blob.stream ? blob.stream() : convertBlobToReadableStream(blob), {
			mimeType: blob.type,
			size: blob.size
		}, options);
	}
	exports.parseBlob = parseBlob;
	/**
	* Convert Blob to ReadableStream
	* Fallback for Safari versions < 14.1
	* @param blob
	*/
	function convertBlobToReadableStream(blob) {
		const fileReader = new FileReader();
		return new ReadableStream({ start(controller) {
			fileReader.onloadend = (event) => {
				let data = event.target.result;
				if (data instanceof ArrayBuffer) data = new Uint8Array(data);
				controller.enqueue(data);
				controller.close();
			};
			fileReader.onerror = (error) => {
				controller.close();
			};
			fileReader.onabort = (error) => {
				controller.close();
			};
			fileReader.readAsArrayBuffer(blob);
		} });
	}
	/**
	* Parse fetched file, using the Web Fetch API
	* @param audioTrackUrl - URL to download the audio track from
	* @param options - Parsing options
	* @returns Metadata
	*/
	async function fetchFromUrl(audioTrackUrl, options) {
		const response = await fetch(audioTrackUrl);
		const fileInfo = {
			size: parseInt(response.headers.get("Content-Length"), 10),
			mimeType: response.headers.get("Content-Type")
		};
		if (response.ok) if (response.body) {
			const res = await parseReadableStream(response.body, fileInfo, options);
			debug("Closing HTTP-readable-stream...");
			if (!response.body.locked) await response.body.cancel();
			debug("HTTP-readable-stream closed.");
			return res;
		} else return parseBlob(await response.blob(), options);
		else throw new Error(`HTTP error status=${response.status}: ${response.statusText}`);
	}
	exports.fetchFromUrl = fetchFromUrl;
}));
//#endregion
export default require_lib();

//# sourceMappingURL=music-metadata-browser.js.map